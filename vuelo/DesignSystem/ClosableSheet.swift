import SwiftUI

/// A full-height system sheet with its own navigation bar and a close button.
struct ClosableSheet<Content: View>: View {
    @ViewBuilder let content: Content
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            content
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
        }
        .tint(.pureWhite)
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }
}
