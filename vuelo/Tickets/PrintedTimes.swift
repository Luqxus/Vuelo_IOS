import CoreGraphics
import Foundation

/// A piece of text found in a picture. `box` is in the picture's own 0...1 units, from the bottom left.
nonisolated struct TextBox: Equatable {
    var text: String
    var box: CGRect
}

/// The times printed on a boarding pass, as minutes after midnight by the clock at each airport.
/// A pass's barcode has none of them, so they are read from the words around it.
nonisolated struct PrintedTimes: Equatable {
    var departs: Int?
    var arrives: Int?

    var isEmpty: Bool { departs == nil && arrives == nil }

    /// A time goes with a label that sits to its left or just above it. Times nothing labels are
    /// ignored: a flight number or a date can look like one.
    static func find(in boxes: [TextBox]) -> PrintedTimes {
        let departure = take(Self.departureLabel, from: boxes)
        var arrival = take(Self.arrivalLabel, from: boxes)
        // One time can't be both.
        if let one = departure, let two = arrival, one.box == two.box { arrival = nil }
        return PrintedTimes(departs: departure?.minutes, arrives: arrival?.minutes)
    }

    // MARK: Labels

    /// "Departure gate" and "arrival terminal" are not times.
    private static let notATime = #"(?!\s*(GATE|TERMINAL|DATE|AIRPORT|CITY|GROUP|ZONE))"#
    private static let departureLabel = regex(#"\b(DEPARTS|DEPARTURE|DEPARTING|DEP|ETD)\b"# + notATime)
    private static let arrivalLabel = regex(#"\b(ARRIVES|ARRIVAL|ARRIVING|ARR|ETA)\b"# + notATime)

    private static func regex(_ pattern: String) -> NSRegularExpression {
        // The patterns are fixed, so they compile.
        try! NSRegularExpression(pattern: pattern)
    }

    private static func range(of expression: NSRegularExpression, in text: String) -> Range<String.Index>? {
        expression.firstMatch(in: text, range: NSRange(text.startIndex..., in: text))
            .flatMap { Range($0.range, in: text) }
    }

    // MARK: Times

    private static let withColon = regex(#"(?<![\d:.])(\d{1,2})[:.h](\d{2})(?:\s*([AaPp])\.?[Mm]?)?(?![\d])"#)
    /// "451P" or "1105A", as some printers write them.
    private static let squashed = regex(#"(?<![\d:.])(\d{3,4})\s?([AaPp])(?![A-Za-z])"#)

    /// The first time in `text`.
    static func time(in text: String) -> Int? {
        let whole = NSRange(text.startIndex..., in: text)
        func group(_ match: NSTextCheckingResult, _ index: Int) -> String? {
            Range(match.range(at: index), in: text).map { String(text[$0]) }
        }
        var found: [(location: Int, minutes: Int)] = []
        if let match = withColon.firstMatch(in: text, range: whole),
           let hour = group(match, 1).flatMap({ Int($0) }), let minute = group(match, 2).flatMap({ Int($0) }),
           let minutes = minutes(hour: hour, minute: minute, suffix: group(match, 3)) {
            found.append((match.range.location, minutes))
        }
        if let match = squashed.firstMatch(in: text, range: whole), let digits = group(match, 1) {
            let split = digits.count - 2
            if let hour = Int(digits.prefix(split)), let minute = Int(digits.suffix(2)),
               let minutes = minutes(hour: hour, minute: minute, suffix: group(match, 2)) {
                found.append((match.range.location, minutes))
            }
        }
        return found.min { $0.location < $1.location }?.minutes
    }

    private static func minutes(hour: Int, minute: Int, suffix: String?) -> Int? {
        guard (0..<60).contains(minute) else { return nil }
        guard let suffix else { return (0..<24).contains(hour) ? hour * 60 + minute : nil }
        guard (1...12).contains(hour) else { return nil }
        return (hour % 12 + (suffix.uppercased() == "P" ? 12 : 0)) * 60 + minute
    }

    // MARK: Finding

    private static func take(_ label: NSRegularExpression, from boxes: [TextBox]) -> (minutes: Int, box: CGRect)? {
        var best: (minutes: Int, box: CGRect, distance: CGFloat)?
        for labelled in boxes {
            let text = labelled.text.uppercased()
            guard let match = range(of: label, in: text) else { continue }
            // On the same line, after the label.
            if let minutes = time(in: String(text[match.upperBound...])) {
                return (minutes, labelled.box)
            }
            for candidate in boxes where candidate != labelled {
                guard let minutes = time(in: candidate.text), !isLabelled(candidate.text) else { continue }
                guard let distance = distance(from: labelled.box, to: candidate.box) else { continue }
                if distance < best?.distance ?? .infinity { best = (minutes, candidate.box, distance) }
            }
        }
        return best.map { ($0.minutes, $0.box) }
    }

    private static func isLabelled(_ text: String) -> Bool {
        let text = text.uppercased()
        return range(of: departureLabel, in: text) != nil || range(of: arrivalLabel, in: text) != nil
    }

    /// How far a value is from its label, or nil when it isn't where a value would be: on the same line to
    /// the right, or just below and lined up with it.
    private static func distance(from label: CGRect, to value: CGRect) -> CGFloat? {
        let sameLine = abs(value.midY - label.midY) < max(label.height, value.height) * 0.75
        if sameLine, value.minX >= label.midX {
            let gap = max(0, value.minX - label.maxX)
            return gap < 0.35 ? gap : nil
        }
        let below = label.minY - value.maxY
        let lineHeight = max(label.height, 0.02)
        let lined = value.minX < label.maxX + label.width * 0.5 && value.maxX > label.minX - label.width * 0.5
        if below > -lineHeight * 0.3, below < lineHeight * 4, lined {
            return below + abs(value.midX - label.midX) * 0.5
        }
        return nil
    }
}
