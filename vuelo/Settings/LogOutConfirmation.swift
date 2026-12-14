import SwiftUI

struct LogOutConfirmation: View {
    var isWorking = false
    let onLogOut: () -> Void

    var body: some View {
        ConfirmationSheet(title: "Log out of Vuelo?", message: "You will need to sign in again.", confirm: "Log out",
                          confirmIdentifier: "confirmLogOut", isWorking: isWorking, action: onLogOut)
    }
}

#Preview("Log out", traits: .vuelo) {
    LogOutConfirmation(onLogOut: {})
        .background(.charcoal)
}
