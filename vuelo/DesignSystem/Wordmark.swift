import SwiftUI

/// The app's name, as Home shows it.
struct Wordmark: View {
    var body: some View {
        Text("VUELO")
            .font(.mono(20))
            .foregroundStyle(.accentText)
    }
}

extension View {
    /// The wordmark across the top of a screen with no navigation bar, placed as on Home.
    ///
    /// - Returns: The screen under the wordmark.
    func wordmarkHeader() -> some View {
        frame(maxWidth: .infinity, minHeight: 60, alignment: .leading)
            .padding(.leading, 24)
    }

    /// On a pushed screen, the wordmark sits in the navigation bar beside the back button.
    ///
    /// - Parameter shown: Whether to show the wordmark.
    /// - Returns: The screen, with the wordmark if it is shown.
    @ViewBuilder func wordmarkBesideBack(_ shown: Bool = true) -> some View {
        #if os(iOS)
        toolbar {
            if shown {
                ToolbarItem(placement: .topBarLeading) { Wordmark().fixedSize() }
                    // Text, not a button, so it has no glass behind it.
                    .sharedBackgroundVisibility(.hidden)
            }
        }
        #else
        self
        #endif
    }
}
