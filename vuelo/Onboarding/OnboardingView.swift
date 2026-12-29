import SwiftUI

struct OnboardingView: View {
    @State private var viewModel: OnboardingViewModel

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    @Environment(\.locale) private var locale

    private var page: OnboardingPage { viewModel.page }

    var body: some View {
        VStack(spacing: 0) {
            illustration
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .top) { header }
            panel
        }
        .background(.screenBackground)
    }

    private var header: some View {
        HStack {
            Wordmark()
            Spacer()
            if page != .nerd {
                Button("Skip", action: viewModel.finish)
                    .buttonStyle(.plain)
                    .font(.inter(14, semibold: true))
                    .foregroundStyle(.textSecondary)
                    .frame(minWidth: 44, minHeight: 44)
            }
        }
        .frame(minHeight: 60)
        .padding(.leading, 24)
        .padding(.trailing, 30)
    }

    private var panel: some View {
        BottomPanel(cornerRadius: 28) {
            VStack(alignment: .leading, spacing: 0) {
                Text(page.title)
                    .font(.mono(25, relativeTo: .title))
                    .foregroundStyle(.textPrimary)
                Text(page.message)
                    .font(.inter(15, relativeTo: .subheadline))
                    .foregroundStyle(.textSecondary)
                    .frame(minHeight: 44, alignment: .top)
                    .padding(.top, 14)
                dots.padding(.top, 20)
                nextButton.padding(.top, 16)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.top, 34)
            .padding(.bottom, 14)
        }
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(OnboardingPage.allCases, id: \.self) { item in
                Capsule()
                    .fill(item == page ? Color.accentText : .hairline)
                    .frame(width: item == page ? 26 : 8, height: 8)
            }
        }
        .padding(.leading, 6)
        .accessibilityElement()
        .accessibilityLabel("Page \(page.rawValue + 1) of \(OnboardingPage.allCases.count)")
    }

    /// Corners that follow the curve of the screen around them, and are never tighter than 24.
    private var nextShape: ConcentricRectangle {
        ConcentricRectangle(corners: .concentric(minimum: .fixed(24)), isUniform: true)
    }

    private var nextButton: some View {
        Button {
            withAnimation(.smooth) { viewModel.advance() }
        } label: {
            HStack(spacing: 6) {
                ForEach(Array(page.buttonWord.string(in: locale).enumerated()), id: \.offset) { _, letter in
                    SplitFlap(character: letter, tone: .ink, width: 52, height: 64, fontSize: 28)
                        .frame(maxWidth: 52)
                }
                Image(.icArrowRight)
                    .resizable()
                    .frame(width: 28, height: 28)
                    .foregroundStyle(.midnightBlack)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background(.sunshine, in: nextShape)
                    .glassEffect(.clear.interactive(), in: nextShape)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(page == .nerd ? Text("Start") : Text("Next"))
    }

    private var illustration: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 0) {
                ForEach(OnboardingPage.allCases, id: \.self) { item in
                    art(for: item)
                        .containerRelativeFrame(.horizontal)
                        .clipped()
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollIndicators(.hidden)
        .scrollPosition(id: scrolledPage)
        .accessibilityHidden(true)
    }

    private var scrolledPage: Binding<OnboardingPage?> {
        Binding(
            get: { viewModel.page },
            set: { if let page = $0 { viewModel.page = page } }
        )
    }

    /// Picks the artwork at the top of a page.
    ///
    /// - Parameter page: The page.
    /// - Returns: Its artwork.
    @ViewBuilder private func art(for page: OnboardingPage) -> some View {
        switch page {
        case .tickets: TicketsArt()
        case .gate: GateArt()
        case .nerd: NerdArt()
        }
    }
}

// MARK: - Illustrations

/// Decorative art is laid out on the 390 x 410 area of the design and scaled to fit.
private struct ArtCanvas<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            let scale = min(proxy.size.width / 390, proxy.size.height / 410)
            ZStack(alignment: .topLeading) { content }
                .frame(width: 390, height: 410, alignment: .topLeading)
                .scaleEffect(scale)
                .position(x: proxy.size.width / 2, y: proxy.size.height / 2)
        }
    }
}

private struct TicketsArt: View {
    var body: some View {
        ArtCanvas {
            board("VL715", "10:15", "LHR", "JFK").offset(x: 24, y: 90)
            board("CZ234", "14:40", "AAL", "YVR").offset(x: 24, y: 234)
        }
    }

    /// A white card with a flight, as on a departure board.
    ///
    /// - Parameters:
    ///   - flight: The flight number.
    ///   - time: When it leaves.
    ///   - from: The code of the airport it leaves from.
    ///   - to: The code of the airport it goes to.
    /// - Returns: The card.
    private func board(_ flight: String, _ time: String, _ from: String, _ to: String) -> some View {
        VStack(spacing: 16) {
            HStack {
                Text(flight).foregroundStyle(.textSecondary)
                Spacer()
                Text(time).foregroundStyle(.accentText)
            }
            .font(.custom("SpaceMono-Bold", fixedSize: 12))
            HStack(spacing: 3) {
                flaps(from)
                Text("→")
                    .font(.custom("SpaceMono-Bold", fixedSize: 24))
                    .foregroundStyle(.accentText)
                    .frame(maxWidth: .infinity)
                flaps(to)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(width: 342, height: 128)
        .background(.surface, in: .rect(cornerRadius: 16))
    }

    /// An airport code on split flaps.
    ///
    /// - Parameter code: The airport's code.
    /// - Returns: One flap for each letter.
    private func flaps(_ code: String) -> some View {
        ForEach(Array(code.enumerated()), id: \.offset) { _, letter in
            SplitFlap(character: letter, tone: .ink, width: 40, height: 58, fontSize: 28)
                .frame(width: 40)
        }
    }
}

private struct GateArt: View {
    var body: some View {
        ArtCanvas {
            VStack(alignment: .leading, spacing: 2) {
                Text("Gate").font(.custom("Inter-SemiBold", fixedSize: 14)).foregroundStyle(.textSecondary)
                Text("B47").font(.custom("SpaceMono-Bold", fixedSize: 60)).foregroundStyle(.textPrimary)
                Text("Boarding in 24 M").font(.custom("Inter-SemiBold", fixedSize: 14)).foregroundStyle(.alertText)
            }
            .padding(.leading, 24)
            .frame(width: 200, height: 170, alignment: .leading)
            .background(.surface, in: .rect(cornerRadius: 32))
            .offset(x: 40, y: 40)

            Image(.icShieldTick)
                .resizable()
                .frame(width: 48, height: 48)
                .foregroundStyle(.midnightBlack)
                .frame(width: 86, height: 86)
                .background(.sunshine, in: .circle)
                .offset(x: 246, y: 20)

            pill("Check-in finished", color: Color("Mint")).offset(x: 150, y: 236)
            pill("Counter closes in 32 M", color: .blush).offset(x: 48, y: 298)
        }
    }

    /// A coloured label in the gate artwork.
    ///
    /// - Parameters:
    ///   - text: The label.
    ///   - color: What it is filled with.
    /// - Returns: The label.
    private func pill(_ text: LocalizedStringKey, color: Color) -> some View {
        Text(text)
            .font(.custom("Inter-SemiBold", fixedSize: 13))
            .foregroundStyle(.midnightBlack)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 8)
            .frame(width: 200, height: 46)
            .background(color, in: .capsule)
    }
}

private struct NerdArt: View {
    var body: some View {
        ArtCanvas {
            backdrop("VUELO", x: -40, y: -90)
            backdrop("ELOVU", x: -90, y: 60)
            backdrop("LOVUE", x: -140, y: 220)

            Image(.globe)
                .resizable()
                .frame(width: 260, height: 260)
                .overlay {
                    Image(.icPlane)
                        .resizable()
                        .frame(width: 72, height: 72)
                        .foregroundStyle(.textPrimary)
                }
                .offset(x: 50, y: 55)

            chip("Altitude", "37,000 ft").offset(x: 40, y: 30)
            chip("Speed", "488 kt").offset(x: 214, y: 266)
        }
    }

    /// Large, faint text behind the artwork.
    ///
    /// - Parameters:
    ///   - text: The text.
    ///   - x: How far to move it right from its place.
    ///   - y: How far to move it down from its place.
    /// - Returns: The text.
    private func backdrop(_ text: String, x: CGFloat, y: CGFloat) -> some View {
        Text(text)
            .font(.custom("SpaceMono-Bold", fixedSize: 143))
            .foregroundStyle(.textPrimary.opacity(0.07))
            .fixedSize()
            .offset(x: x, y: y)
    }

    /// A small card with one fact about a flight.
    ///
    /// - Parameters:
    ///   - label: What the fact is.
    ///   - value: The fact.
    /// - Returns: The card.
    private func chip(_ label: LocalizedStringKey, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.custom("Inter-SemiBold", fixedSize: 11)).foregroundStyle(.textSecondary)
            Text(value).font(.custom("SpaceMono-Bold", fixedSize: 18)).foregroundStyle(.textPrimary)
        }
        .padding(.leading, 16)
        .frame(width: 140, height: 70, alignment: .leading)
        .background(.surface, in: .rect(cornerRadius: 20))
    }
}

#Preview("Onboarding 1 · Tickets", traits: .vuelo) {
    OnboardingView(viewModel: OnboardingViewModel(page: .tickets, session: AppServices.preview().session))
}

#Preview("Onboarding 2 · Gate", traits: .vuelo) {
    OnboardingView(viewModel: OnboardingViewModel(page: .gate, session: AppServices.preview().session))
}

#Preview("Onboarding 3 · Nerd stats", traits: .vuelo) {
    OnboardingView(viewModel: OnboardingViewModel(page: .nerd, session: AppServices.preview().session))
}
