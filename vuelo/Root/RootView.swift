import SwiftUI

struct RootView: View {
    @State private var viewModel: RootViewModel
    @Environment(\.scenePhase) private var scenePhase

    init(services: AppServices) {
        _viewModel = State(initialValue: RootViewModel(services: services))
    }

    /// The nearest thing to a navigation push for steps you can't go back from.
    private var forward: AnyTransition { AnyTransition(.push(from: .trailing)) }

    var body: some View {
        ZStack {
            switch viewModel.stage {
            case .onboarding:
                OnboardingView(viewModel: viewModel.onboarding())
                    .transition(forward)
            case .signedOut:
                AuthFlow(viewModel: viewModel.authFlow())
                    .transition(forward)
            case .createPIN:
                PINSetupView(viewModel: viewModel.pinSetup())
                    .transition(forward)
            case .locked:
                UnlockView(viewModel: viewModel.unlock())
                    .transition(.opacity)
            case .offerBiometrics:
                if let kind = viewModel.biometryKind {
                    EnableBiometricsView(viewModel: viewModel.enableBiometrics(kind))
                        .transition(forward)
                }
            case .ready:
                HomeView(viewModel: viewModel.home(), settings: viewModel.settings)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.screenBackground)
        .environment(\.locale, viewModel.locale)
        .onChange(of: viewModel.appearance, initial: true) { AppearanceSettings.apply(viewModel.appearance) }
        .animation(viewModel.stage == .locked ? nil : .smooth(duration: 0.35), value: viewModel.stage)
        .task { await viewModel.refreshAirports() }
        .onChange(of: viewModel.reminded, initial: true) { Task { await viewModel.updateReminders() } }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { viewModel.lock() }
            if phase == .active {
                Task {
                    await viewModel.refreshAirports()
                    await viewModel.updateReminders()
                }
            }
        }
    }
}

#Preview("App", traits: .vuelo) {
    RootView(services: .preview())
}
