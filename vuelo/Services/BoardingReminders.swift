import CoreLocation
import Foundation
import MapKit
import UserNotifications

/// A notification for the phone to show at a set moment.
nonisolated struct Reminder: Equatable, Sendable {
    var id: String
    var at: Date
    var title: String
    var body: String
}

protocol NotificationScheduling {
    /// Asks the first time. False when the person has said no.
    func allowed() async -> Bool
    /// Takes the place of every reminder that was waiting. Ones already shown stay only if their
    /// id is in `current`.
    func replace(with reminders: [Reminder], keeping current: Set<String>) async
}

/// For previews and tests: asks for nothing and shows nothing.
struct NoNotifications: NotificationScheduling {
    func allowed() async -> Bool { false }
    func replace(with reminders: [Reminder], keeping current: Set<String>) async {}
}

/// The phone's own notifications, which arrive with or without a connection.
struct SystemNotifications: NotificationScheduling {
    func allowed() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func replace(with reminders: [Reminder], keeping current: Set<String>) async {
        let center = UNUserNotificationCenter.current()
        center.removeAllPendingNotificationRequests()
        let gone = await center.deliveredNotifications().map(\.request.identifier).filter { !current.contains($0) }
        center.removeDeliveredNotifications(withIdentifiers: gone)
        for reminder in reminders {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(
                timeInterval: max(1, reminder.at.timeIntervalSinceNow), repeats: false
            )
            try? await center.add(UNNotificationRequest(identifier: reminder.id, content: content, trigger: trigger))
        }
    }
}

/// Shows a reminder even when the app is open.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}

/// Reminds you of each flight an hour before boarding.
final class BoardingReminders {
    /// The phone keeps at most 64 waiting.
    private static let limit = 60

    private let center: any NotificationScheduling
    private let timeZone: (String) async -> TimeZone?
    private let now: () -> Date
    private var latest = 0
    private var replacing: Task<Void, Never>?

    /// `timeZone` is an airport's, by its code.
    init(center: any NotificationScheduling = NoNotifications(),
         timeZone: @escaping (String) async -> TimeZone? = { _ in nil }, now: @escaping () -> Date = Date.init) {
        self.center = center
        self.timeZone = timeZone
        self.now = now
    }

    /// Call whenever the passes or the language change.
    func update(passes: [Pass], locale: Locale, live: [Pass.ID: LiveDetails] = [:]) async {
        latest += 1
        let call = latest
        var reminders: [Reminder] = []
        for pass in passes where reminders.count < Self.limit {
            // Long gone, whatever the time zone: don't look it up.
            guard pass.departure.timeIntervalSince(now()) > -86_400 else { continue }
            // Better no reminder than one hours off. It is tried again when the app comes back.
            guard let zone = await timeZone(pass.fromCode) else { continue }
            let reminder = Self.reminder(for: pass, in: zone, locale: locale, live: live[pass.id])
            if reminder.at > now() { reminders.append(reminder) }
        }
        // Don't ask for permission until there is something to send.
        if !reminders.isEmpty, await !center.allowed() { return }
        // One at a time, or an older list could be added on top of a newer one.
        let earlier = replacing
        let task = Task {
            await earlier?.value
            // A newer call knows better.
            guard call == latest else { return }
            await center.replace(with: reminders, keeping: Set(passes.map(Self.id)))
        }
        replacing = task
        await task.value
    }

    static func id(of pass: Pass) -> String { "boarding-\(pass.id.uuidString)" }

    /// `live` moves boarding for a delayed flight; the pass's own times already have the delay.
    static func reminder(for pass: Pass, in zone: TimeZone, locale: Locale, live: LiveDetails? = nil) -> Reminder {
        let boarding = live?.boarding(of: pass) ?? pass.boarding
        let departure = pass.departure
        // A scanned barcode carries no boarding time; boarding usually starts half an hour before departure.
        let clock = (boarding ?? departure.addingTimeInterval(-1_800)).addingTimeInterval(-3_600)
        // The pass keeps the airport's clock as if it were GMT.
        let at = clock.addingTimeInterval(-TimeInterval(zone.secondsFromGMT(for: clock)))
        let title: LocalizedStringResource = boarding == nil ? "Your flight is coming up" : "Boarding in 1 hour"
        let flight = pass.flightNumber
        let city = pass.toCity
        let line: LocalizedStringResource = if let boarding {
            "\(flight) to \(city) boards at \(PassFormat.time(boarding))."
        } else {
            "\(flight) to \(city) departs at \(PassFormat.time(departure))."
        }
        var body = line.string(in: locale)
        if let gate = pass.gate, !gate.isEmpty {
            let text: LocalizedStringResource = "Gate \(gate)."
            body += " " + text.string(in: locale)
        }
        return Reminder(id: id(of: pass), at: at, title: title.string(in: locale), body: body)
    }
}

/// Airports' time zones, asked of Maps once each and then kept, so reminders work offline.
final class AirportTimeZones {
    private static let key = "airportTimeZones"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func zone(of airport: Airport?) async -> TimeZone? {
        guard let airport else { return nil }
        let known = defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:]
        if let zone = known[airport.code].flatMap(TimeZone.init(identifier:)) { return zone }
        guard let latitude = airport.latitude, let longitude = airport.longitude else { return nil }
        let request = MKReverseGeocodingRequest(location: CLLocation(latitude: latitude, longitude: longitude))
        guard let zone = try? await request?.mapItems.first?.timeZone else { return nil }
        // Read again: another airport may have been kept while this one was asked about.
        var kept = defaults.dictionary(forKey: Self.key) as? [String: String] ?? [:]
        kept[airport.code] = zone.identifier
        defaults.set(kept, forKey: Self.key)
        return zone
    }
}
