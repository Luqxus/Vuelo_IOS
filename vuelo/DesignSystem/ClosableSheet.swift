import SwiftUI

/// A full-height system sheet with its own navigation bar and a close button.
struct ClosableSheet<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .boardSheetBackground()
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        .tint(.textPrimary)
        .presentationDetents([.large])
    }
}

extension View {
    /// In light mode a sheet is the same grey as the screens, so that white cards and tickets show on it.
    func boardSheetBackground() -> some View { modifier(BoardSheetBackground()) }
}

private struct BoardSheetBackground: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // Dark keeps the system's own sheet.
            .background { if colorScheme == .light { Color.screenBackground.ignoresSafeArea() } }
    }
}
