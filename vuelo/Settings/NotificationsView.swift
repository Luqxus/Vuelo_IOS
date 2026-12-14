import SwiftUI

/// Flight alerts aren't built yet, so there is never anything to list.
struct NotificationsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Text("No notifications yet")
                    .font(.mono(18, relativeTo: .headline))
                    .foregroundStyle(.pureWhite)
                Text("Flight alerts are coming soon.")
                    .font(.inter(14, relativeTo: .subheadline))
                    .foregroundStyle(.silverMist)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Notifications")
                        .font(.mono(15, relativeTo: .headline))
                        .foregroundStyle(.pureWhite)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(.pureWhite)
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
    }
}

#Preview("Notifications", traits: .vuelo) {
    NotificationsView()
}
