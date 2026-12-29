import SwiftUI

extension View {
    /// A status chip: the status's colour, solid, under clear glass, with a dark label.
    ///
    /// - Parameters:
    ///   - color: The status's colour.
    ///   - width: The chip's width, or nil to fit the label.
    /// - Returns: The label as a chip.
    func chip(_ color: Color, width: CGFloat? = nil) -> some View {
        foregroundStyle(.midnightBlack)
            .padding(.horizontal, width == nil ? 16 : 0)
            .frame(width: width)
            .frame(height: 28)
            // Clear glass over a solid fill: tinted glass dulls the colour.
            .background(color, in: .capsule)
            .glassEffect(.clear, in: .capsule)
    }
}
