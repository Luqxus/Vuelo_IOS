import SwiftUI

extension View {
    /// For the first screen of a flow, which draws its own header.
    ///
    /// - Returns: The screen without a navigation bar.
    func hidesNavigationBar() -> some View {
        #if os(iOS) || os(visionOS)
        self.toolbar(.hidden, for: .navigationBar)
        #else
        self
        #endif
    }
}
