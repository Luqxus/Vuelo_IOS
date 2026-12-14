import SwiftUI

struct HomeView: View {
    @State private var viewModel: HomeViewModel
    @State private var scrollPosition = ScrollPosition()
    @State private var scrollOffset: CGFloat = 0
    @State private var viewport: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    private let settings: () -> SettingsViewModel

    init(viewModel: HomeViewModel, settings: @escaping () -> SettingsViewModel) {
        _viewModel = State(initialValue: viewModel)
        self.settings = settings
    }

    private let markers: [Color] = [.sunshine, .lavender, .skyBlue, .silverMist, Color("Mint")]

    var body: some View {
        NavigationStack {
            home
                #if os(iOS)
                .toolbarVisibility(.hidden, for: .navigationBar)
                #endif
                .navigationDestination(item: $viewModel.detailsPass) { pass in
                    PassDetailsView(viewModel: viewModel.detailsViewModel(for: pass))
                }
        }
        .tint(.pureWhite)
    }

    private var home: some View {
        VStack(spacing: 0) {
            header

            if viewModel.passes.isEmpty {
                emptyState
            } else {
                board
            }
        }
        .overlay(alignment: .bottomTrailing) { bottomBar.ignoresSafeArea(edges: .bottom) }
        // The cards have fixed heights, so larger text would be cut off.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .background(.midnightBlack)
        .task { await viewModel.sync() }
        .task { await viewModel.loadAccount() }
        .sheet(isPresented: $viewModel.isShowingSettings) {
            SettingsView(viewModel: settings())
        }
        .sheet(isPresented: $viewModel.isShowingNotifications) {
            NotificationsView()
        }
        .sheet(isPresented: $viewModel.isAddingFlight) {
            AddFlightView(viewModel: viewModel.addFlightViewModel())
        }
    }

    private var header: some View {
        HStack {
            Wordmark()
            Spacer()
            TopBarActions(initials: viewModel.initials, onNotifications: viewModel.showNotifications,
                          onSettings: viewModel.showSettings)
        }
        .frame(minHeight: 60)
        .padding(.leading, 24)
        .padding(.trailing, 16)
    }

    private var board: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("DEPARTURES")
                    .font(.mono(22))
                    .tracking(0.88)
                    .foregroundStyle(.pureWhite)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                LocalizedText(viewModel.countText)
                    .font(.monoRegular(12))
                    .foregroundStyle(.silverMist)
                    .accessibilityIdentifier("passCount")
                    .accessibilityValue(viewModel.isBackedUp ? Text("backed up") : Text("on this phone"))
            }
            .padding(.horizontal, 24)
            .padding(.top, 10)

            ScrollView {
                stack
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.sync() }
            .scrollPosition($scrollPosition)
            .onScrollGeometryChange(for: CGFloat.self, of: \.contentOffset.y) { _, offset in scrollOffset = offset }
            .onGeometryChange(for: CGFloat.self, of: \.size.height) { viewport = $0 }
            .ignoresSafeArea(edges: .bottom)
            .onChange(of: viewModel.passes) { withAnimation { scrollToOpen() } }
        }
    }

    private func scrollToOpen() {
        guard let open = viewModel.openIndex else { return }
        scrollPosition.scrollTo(y: StackLayout.scroll(open: open, current: scrollOffset, viewport: viewport))
    }

    private var stack: some View {
        ZStack(alignment: .top) {
            ForEach(Array(viewModel.passes.enumerated()), id: \.element.id) { index, pass in
                PassCard(pass: pass, day: viewModel.day(of: pass, locale: locale), marker: markers[index % markers.count],
                         isExpired: viewModel.isExpired(pass), isOpen: viewModel.openID == pass.id, onTap: { tap(pass) },
                         onDetails: { viewModel.showDetails(of: pass) })
                .offset(y: StackLayout.offset(of: index, open: viewModel.openIndex))
                .zIndex(Double(index))
            }
        }
        .padding(.horizontal, 16)
        .frame(height: StackLayout.contentHeight(count: viewModel.passes.count, open: viewModel.openIndex),
               alignment: .top)
    }

    private func tap(_ pass: Pass) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.15)) {
            viewModel.tap(pass)
            scrollToOpen()
        }
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            ZStack {
                Image(.globe)
                    .resizable()
                    .frame(width: 200, height: 200)
                RouteArc()
                    .stroke(.coral, style: StrokeStyle(lineWidth: 3, dash: [14, 10]))
                    .frame(width: 320, height: 144)
                    .offset(y: 18)
                Image(.icPlane)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 88, height: 88)
                    .foregroundStyle(.pureWhite)
                    .rotationEffect(.degrees(-20))
                    .offset(x: -44, y: -53)
            }
            .accessibilityHidden(true)
            .padding(.bottom, 62)

            Text("YOUR BOARD IS CLEAR")
                .font(.mono(22))
                .foregroundStyle(.pureWhite)
            (viewModel.loadFailed
                 ? Text("We couldn't read your saved passes.")
                 : Text("Add a boarding pass before your next trip\nand it will be ready at the gate."))
                .font(.inter(15))
                .foregroundStyle(.silverMist)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 54)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var bottomBar: some View {
        HStack(spacing: 14) {
            if viewModel.passes.isEmpty {
                Button(action: viewModel.addFlight) {
                    HStack(spacing: 8) {
                        Text("Add your first pass").font(.inter(14, semibold: true))
                        Image(.icArrowRight).renderingMode(.template)
                    }
                    .foregroundStyle(.sunshine)
                }
            }
            Button(action: viewModel.addFlight) {
                Image(.icAdd)
                    .renderingMode(.template)
                    .foregroundStyle(.midnightBlack)
                    .frame(width: 64, height: 64)
                    // Clear glass over the solid yellow, as on the number pad.
                    .background(.sunshine, in: .circle)
                    .contentShape(.circle)
                    .glassEffect(.clear.interactive(), in: .circle)
                    .shadow(color: .black.opacity(0.5), radius: 10, y: 8)
            }
            // The glass gives its own press response.
            .buttonStyle(.plain)
            .accessibilityLabel("Add flight")
        }
        .padding(.trailing, 24)
        .padding(.bottom, 36)
    }
}

/// The dashed flight path over the globe.
private struct RouteArc: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
            path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.6),
                              control: CGPoint(x: rect.width * 0.4, y: -rect.height * 0.775))
        }
    }
}

#if DEBUG
#Preview("Passes", traits: .vuelo) {
    HomeView(viewModel: HomeViewModel(store: InMemoryPassStore(Pass.samples())),
             settings: { SettingsViewModel(services: .preview()) })
}

#Preview("Two passes", traits: .vuelo) {
    HomeView(viewModel: HomeViewModel(store: InMemoryPassStore(Array(Pass.samples().prefix(2)))),
             settings: { SettingsViewModel(services: .preview()) })
}

#Preview("No passes", traits: .vuelo) {
    HomeView(viewModel: HomeViewModel(store: InMemoryPassStore()),
             settings: { SettingsViewModel(services: .preview()) })
}
#endif
