#if os(iOS)
import SwiftUI

/// The Android app's palette (core/designsystem/theme/Color.kt), light and dark.
nonisolated enum Theme {
    static let primary = color(0x2F57E8, 0x4B6EF5)
    static let primaryTint = color(0xE8EDFF, 0x1C2755)
    static let background = color(0xEFF0F3, 0x0C0E13)
    static let surface = color(0xFFFFFF, 0x161922)
    static let ink = color(0x1B2140, 0xE9ECF5)
    static let muted = color(0x8A90A8, 0x9AA1B8)
    static let outline = color(0xB9BCC8, 0x3C4254)
    static let hairline = color(0xF1F4FF, 0x272B38)
    static let green = color(0x3FA76A, 0x5FD08C)
    static let greenTint = color(0xE6F5EC, 0x14301F)
    static let danger = color(0xD93B4B, 0xFF6B7A)

    private static func color(_ light: Int, _ dark: Int) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}

/// The header's lower edge: it dips in the middle and rounds off at the sides.
struct HeaderWave: Shape {
    func path(in r: CGRect) -> Path {
        let w = r.width, h = r.height, dip = r.height * 0.75
        var p = Path()
        p.move(to: .zero)
        p.addLine(to: CGPoint(x: w, y: 0))
        p.addLine(to: CGPoint(x: w, y: h))
        p.addCurve(to: CGPoint(x: w * 0.86, y: 0), control1: CGPoint(x: w, y: h * 0.4), control2: CGPoint(x: w * 0.94, y: 0))
        p.addLine(to: CGPoint(x: w * 0.78, y: 0))
        p.addCurve(to: CGPoint(x: w * 0.60, y: dip), control1: CGPoint(x: w * 0.70, y: 0), control2: CGPoint(x: w * 0.70, y: dip))
        p.addLine(to: CGPoint(x: w * 0.40, y: dip))
        p.addCurve(to: CGPoint(x: w * 0.22, y: 0), control1: CGPoint(x: w * 0.30, y: dip), control2: CGPoint(x: w * 0.30, y: 0))
        p.addLine(to: CGPoint(x: w * 0.14, y: 0))
        p.addCurve(to: CGPoint(x: 0, y: h), control1: CGPoint(x: w * 0.06, y: 0), control2: CGPoint(x: 0, y: h * 0.4))
        p.closeSubpath()
        return p
    }
}

extension View {
    /// A grey page under a white header with the cut below it. The content scrolls under the header.
    func waveHeaderPage() -> some View {
        safeAreaInset(edge: .top, spacing: 0) {
            HeaderWave()
                .fill(Theme.surface)
                .frame(height: 28)
                .background(alignment: .top) {
                    Theme.surface.frame(height: 200).offset(y: -200)
                }
                .allowsHitTesting(false)
        }
        .background(Theme.background)
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }
}

/// One of the Android app's icons (converted from its vector drawables), tinted by the foreground colour.
struct AppIcon: View {
    let name: String
    var size: CGFloat = 24

    init(_ name: String, size: CGFloat = 24) {
        self.name = name
        self.size = size
    }

    var body: some View {
        Image(name).resizable().scaledToFit().frame(width: size, height: size).accessibilityHidden(true)
    }
}

/// The airplane turned to point along the route (the artwork's nose points up).
struct PlaneIcon: View {
    var size: CGFloat

    var body: some View {
        AppIcon("ic_airplane", size: size).rotationEffect(.degrees(90)).foregroundStyle(Theme.muted)
    }
}

struct DashedLine: View {
    var body: some View {
        Line()
            .stroke(Theme.outline, style: StrokeStyle(lineWidth: 1, dash: [1.5, 3]))
            .frame(height: 1)
    }

    private struct Line: Shape {
        func path(in r: CGRect) -> Path {
            Path { $0.move(to: CGPoint(x: 0, y: r.midY)); $0.addLine(to: CGPoint(x: r.maxX, y: r.midY)) }
        }
    }
}

/// CODE - - - plane - - - CODE, with each city under its code.
struct RouteHeader: View {
    let fromCode, fromCity, toCode, toCity: String
    var codeSize: CGFloat = 32

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 4) {
                Text(fromCode).font(.system(size: codeSize)).foregroundStyle(Theme.ink).lineLimit(1).fixedSize()
                DashedLine().padding(.leading, 6)
                PlaneIcon(size: codeSize * 0.8)
                DashedLine().padding(.trailing, 6)
                Text(toCode).font(.system(size: codeSize)).foregroundStyle(Theme.ink).lineLimit(1).fixedSize()
            }
            HStack {
                Text(fromCity)
                Spacer()
                Text(toCity)
            }
            .font(.caption)
            .lineLimit(1)
            .foregroundStyle(Theme.muted)
        }
    }
}

/// A faint dotted world map (the outlines of the Android app's WorldMapBackdrop).
struct WorldMapBackdrop: View {
    var body: some View {
        Canvas { context, size in
            var land = Path()
            for points in Self.continents {
                let corners = stride(from: 0, to: points.count, by: 2).map {
                    CGPoint(x: points[$0] * size.width / 527, y: points[$0 + 1] * size.height / 325)
                }
                land.addLines(corners)
                land.closeSubpath()
            }
            var dots = Path()
            for y in stride(from: 2.5, to: size.height, by: 5) {
                for x in stride(from: 2.5, to: size.width, by: 5) where land.contains(CGPoint(x: x, y: y)) {
                    dots.addEllipse(in: CGRect(x: x - 1.3, y: y - 1.3, width: 2.6, height: 2.6))
                }
            }
            context.fill(dots, with: .color(Theme.primary.opacity(0.11)))
        }
        .accessibilityHidden(true)
    }

    private static let continents: [[CGFloat]] = [
        [35, 98, 62, 82, 104, 86, 128, 72, 170, 70, 196, 84, 182, 100, 205, 112, 190, 132, 170, 140, 160, 166, 142, 176, 150, 192, 132, 186, 112, 160, 92, 140, 88, 118, 60, 108],
        [205, 62, 244, 54, 258, 68, 236, 96, 218, 92],
        [158, 196, 182, 188, 218, 206, 232, 222, 214, 246, 200, 272, 182, 300, 174, 292, 176, 252, 160, 224],
        [250, 112, 262, 92, 292, 80, 322, 86, 352, 70, 410, 66, 468, 78, 500, 92, 478, 108, 480, 128, 458, 124, 446, 150, 428, 172, 414, 160, 402, 192, 386, 160, 366, 170, 352, 150, 330, 156, 316, 134, 290, 132, 254, 136],
        [250, 146, 290, 142, 316, 152, 336, 182, 352, 184, 334, 212, 328, 244, 308, 266, 296, 244, 292, 210, 268, 202, 244, 178],
        [420, 232, 446, 218, 470, 226, 486, 248, 474, 268, 448, 260, 422, 262],
    ]
}

/// The app's filled button: a rounded rectangle, not a pill.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Theme.primary.opacity(configuration.isPressed ? 0.8 : 1), in: .rect(cornerRadius: 16))
    }
}
#endif
