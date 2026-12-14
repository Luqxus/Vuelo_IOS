import SwiftUI

/// Asks before doing something that can't be taken back.
struct ConfirmationSheet: View {
    let title: LocalizedStringKey
    let message: LocalizedStringKey
    let confirm: LocalizedStringKey
    let confirmIdentifier: String
    var isWorking = false
    let action: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 12) {
            Text(title)
                .font(.mono(18, relativeTo: .headline))
                .foregroundStyle(.pureWhite)
            Text(message)
                .font(.inter(14, relativeTo: .subheadline))
                .foregroundStyle(.silverMist)
                .multilineTextAlignment(.center)
            Button(confirm, action: action)
                .buttonStyle(ActionButtonStyle(background: .coral))
                .disabled(isWorking)
                .accessibilityIdentifier(confirmIdentifier)
                .padding(.top, 28)
            Button { dismiss() } label: {
                Text("Cancel")
                    .font(.inter(15, semibold: true))
                    .foregroundStyle(.pureWhite)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(.silverMist, lineWidth: 1))
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.top, 28)
        .frame(maxHeight: .infinity, alignment: .top)
        .presentationDetents([.height(280)])
        .presentationBackground(.charcoal)
    }
}
