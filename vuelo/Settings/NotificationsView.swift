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
            .background(.midnightBlack)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text("Notifications")
                        .font(.mono(15, relativeTo: .headline))
                        .foregroundStyle(.pureWhite)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close", systemImage: "chevron.left") { dismiss() }
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(.pureWhite)
        .presentationDragIndicator(.visible)
        .presentationBackground(.midnightBlack)
        .preferredColorScheme(.dark)
    }
}

#Preview("Notifications", traits: .vuelo) {
    NotificationsView()
}
