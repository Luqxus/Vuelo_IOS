import SwiftUI

enum OnboardingPage: Int, CaseIterable {
    case tickets, gate, nerd

    var title: LocalizedStringKey {
        switch self {
        case .tickets: "Every ticket,\none place"
        case .gate: "Never miss\nyour gate"
        case .nerd: "Nerd out\nmid-flight"
        }
    }

    var message: LocalizedStringKey {
        switch self {
        case .tickets: "Your flights, gates and boarding passes, ready when you are."
        case .gate: "Live countdowns for check-in, the counter and boarding."
        case .nerd: "Follow your plane on the map with altitude, speed and more."
        }
    }

    var buttonWord: LocalizedStringResource { self == .nerd ? "START" : "NEXT" }
}

@Observable
final class OnboardingViewModel {
    var page: OnboardingPage

    private let session: SessionService

    init(page: OnboardingPage = .tickets, session: SessionService) {
        self.page = page
        self.session = session
    }

    /// Goes to the next page, or finishes on the last one.
    func advance() {
        if page == .nerd { finish() } else { move(by: 1) }
    }

    /// Moves through the pages. Does nothing at either end.
    ///
    /// - Parameter step: How many pages to move: 1 for the next, -1 for the one before.
    func move(by step: Int) {
        guard let next = OnboardingPage(rawValue: page.rawValue + step) else { return }
        page = next
    }

    /// Ends onboarding, which is then not shown again.
    func finish() {
        session.finishOnboarding()
    }
}
