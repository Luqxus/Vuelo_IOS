import CoreText
import SwiftUI

extension Font {
    /// Space Mono: headings, flaps and keypad digits.
    ///
    /// - Parameters:
    ///   - size: The size at the default text size.
    ///   - style: The text style whose scaling it follows.
    /// - Returns: The font.
    static func mono(_ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom("SpaceMono-Bold", size: size, relativeTo: style)
    }

    /// Space Mono Regular: the small labels of the departure board.
    ///
    /// - Parameters:
    ///   - size: The size at the default text size.
    ///   - style: The text style whose scaling it follows.
    /// - Returns: The font.
    static func monoRegular(_ size: CGFloat, relativeTo style: TextStyle = .body) -> Font {
        .custom("SpaceMono-Regular", size: size, relativeTo: style)
    }

    /// Inter: body copy and controls.
    ///
    /// - Parameters:
    ///   - size: The size at the default text size.
    ///   - semibold: Whether to use the heavier weight.
    ///   - style: The text style whose scaling it follows.
    /// - Returns: The font.
    static func inter(_ size: CGFloat, semibold: Bool = false, relativeTo style: TextStyle = .body) -> Font {
        .custom(semibold ? "Inter-SemiBold" : "Inter-Regular", size: size, relativeTo: style)
    }
}

enum AppFonts {
    /// Registers the bundled fonts for this process, so no Info.plist entry is needed.
    static func register() {
        for name in ["Inter-Regular", "Inter-SemiBold", "SpaceMono-Regular", "SpaceMono-Bold"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else {
                assertionFailure("Missing font \(name)")
                continue
            }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
