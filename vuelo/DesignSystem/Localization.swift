import SwiftUI

extension LocalizedStringResource {
    /// The same text, to be looked up in `locale`'s language.
    ///
    /// - Parameter locale: The language to use.
    /// - Returns: The text, set to that language.
    nonisolated func `in`(_ locale: Locale) -> LocalizedStringResource {
        var copy = self
        copy.locale = locale
        return copy
    }

    /// Looks the text up in a language.
    ///
    /// - Parameter locale: The language to use.
    /// - Returns: The translated text.
    nonisolated func string(in locale: Locale) -> String {
        String(localized: self.in(locale))
    }
}

/// Shows text that was chosen outside a view, such as an error, in the app's language.
struct LocalizedText: View {
    @Environment(\.locale) private var locale
    private let resource: LocalizedStringResource

    init(_ resource: LocalizedStringResource) {
        self.resource = resource
    }

    var body: some View {
        Text(resource.in(locale))
    }
}
