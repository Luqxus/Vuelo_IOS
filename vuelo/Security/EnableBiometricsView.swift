import SwiftUI

struct EnableBiometricsView: View {
    @State private var viewModel: EnableBiometricsViewModel

    init(viewModel: EnableBiometricsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var kind: BiometryKind { viewModel.kind }

    var body: some View {
        PromptScreen(
            title: "Unlock faster\nwith \(kind.name)",
            message: kind == .touchID
                ? "Open Vuelo with your fingerprint. Your PIN always works too."
                : "Open Vuelo with a glance. Your PIN always works too.",
            note: "You can change this anytime in Settings.",
            primaryTitle: "Enable \(kind.name)",
            primaryAction: { Task { await viewModel.enable() } },
            secondaryTitle: "Not now",
            secondaryAction: viewModel.skip,
            isWorking: viewModel.isWorking
        ) {
            Image(systemName: kind.symbol)
                .font(.system(size: 72, weight: .light))
        }
    }
}

#Preview("Enable Face ID", traits: .vuelo) {
    EnableBiometricsView(viewModel: EnableBiometricsViewModel(kind: .faceID, services: .preview()))
}

#Preview("Enable Touch ID", traits: .vuelo) {
    EnableBiometricsView(viewModel: EnableBiometricsViewModel(kind: .touchID, services: .preview()))
}
