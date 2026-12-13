import Foundation

/// Where the cards of the pass stack go. The open card keeps its place; those below slide down.
nonisolated enum StackLayout {
    static let closedHeight: CGFloat = 72
    static let openHeight: CGFloat = 400
    static let top: CGFloat = 8
    /// Distance between closed cards; each covers the foot of the one above.
    static let step: CGFloat = 60
    static let gapBelowOpen: CGFloat = 8
    /// Room kept at the bottom of the screen for the add button.
    static let bottomInset: CGFloat = 112

    static func offset(of index: Int, open: Int?) -> CGFloat {
        let closed = top + CGFloat(index) * step
        guard let open, index > open else { return closed }
        return closed + openHeight + gapBelowOpen - step
    }

    static func contentHeight(count: Int, open: Int?) -> CGFloat {
        guard count > 0 else { return 0 }
        let lastHeight = open == count - 1 ? openHeight : closedHeight
        return offset(of: count - 1, open: open) + lastHeight + bottomInset
    }

    /// How far to scroll so the open card clears the add button: only as far as needed,
    /// never back up, and never past the card's own top.
    static func scroll(open: Int, current: CGFloat, viewport: CGFloat) -> CGFloat {
        let cardTop = offset(of: open, open: open)
        let needed = cardTop + openHeight - (viewport - bottomInset)
        return min(max(current, needed), cardTop - top)
    }
}
