import MapKit
import SwiftUI

/// Where the flight is, with its height and speed.
struct NerdStatsView: View {
    @State private var viewModel: FlightViewModel
    @State private var shownWeather: AirportWeather?
    @Environment(\.locale) private var locale

    init(viewModel: FlightViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var pass: Pass { viewModel.pass }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if !positions.isEmpty || !viewModel.airports.isEmpty {
                    map
                }
                if let status = viewModel.status {
                    stats(status)
                } else if let message = viewModel.message {
                    Text(message)
                        .font(.inter(14, relativeTo: .subheadline))
                        .foregroundStyle(.textSecondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 120)
                } else {
                    ProgressView().tint(.textPrimary).frame(maxWidth: .infinity).padding(.top, 120)
                }
            }
            .padding(24)
        }
        .refreshable {
            await viewModel.load(fresh: true)
            await viewModel.loadWeather()
        }
        .task {
            await viewModel.load()
            await viewModel.loadWeather()
        }
        .sheet(item: $shownWeather) { WeatherSheet(spot: $0) }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("NERD STATS")
                    .font(.mono(15, relativeTo: .headline))
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    private var header: some View {
        HStack {
            Text(verbatim: "\(pass.fromCode) → \(pass.toCode)")
                .font(.mono(24, relativeTo: .title2))
                .foregroundStyle(.textPrimary)
            Spacer()
            if let status = viewModel.status {
                Text(name(status.state))
                    .font(.mono(11))
                    .chip(status.state == .cancelled ? .coral : Color("Mint"))
            }
        }
    }

    /// Everything known about the flight: how far it is, and its numbers.
    ///
    /// - Parameter status: The flight's status.
    /// - Returns: The progress bar and tiles.
    @ViewBuilder private func stats(_ status: FlightStatus) -> some View {
        if status.positions.isEmpty {
            Text("Live position appears once the flight takes off.")
                .font(.inter(14, relativeTo: .subheadline))
                .foregroundStyle(.textSecondary)
        }
        if status.state == .enroute, let progress = status.progress {
            progressBar(progress, eta: status.eta)
        }
        // After landing the last position is only where tracking stopped, not how the plane is now.
        let current = status.state == .landed ? nil : status.positions.last
        LazyVGrid(columns: [GridItem(spacing: 12), GridItem(spacing: 12)], spacing: 16) {
            if let last = current {
                tile("ALTITUDE", "\(last.altitude.formatted()) ft")
                tile("GROUND SPEED", "\(last.speed) kt")
            }
            if let distance = status.distanceFlown {
                tile("DISTANCE FLOWN", "\(distance.formatted()) nm")
            }
            if let heading = current?.heading {
                tile("HEADING", "\(heading)°")
            }
        }
        if status.positions.count > 1 {
            card("ALTITUDE PROFILE") {
                AltitudeProfile(heights: status.positions.map(\.altitude))
                    .stroke(.accentText, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(height: 64)
                    .accessibilityHidden(true)
            }
        }
        if status.aircraft != nil || status.tail != nil {
            card("AIRCRAFT") {
                Text(verbatim: status.aircraft ?? "–").font(.mono(18)).foregroundStyle(.textPrimary)
                HStack(spacing: 12) {
                    if let tail = status.tail { Text("Tail \(tail)") }
                    if !pass.seat.isEmpty { Text("Seat \(pass.seat)") }
                }
                .font(.inter(13))
                .foregroundStyle(.textSecondary)
            }
        }
        Text("Flight data from FlightAware")
            .font(.inter(12))
            .foregroundStyle(.textSecondary)
            .frame(maxWidth: .infinity)
    }

    private var positions: [FlightStatus.Position] { viewModel.status?.positions ?? [] }

    /// The route flown, if any, and the weather at each end.
    private var map: some View {
        let route = positions.map { CLLocationCoordinate2D(latitude: $0.latitude, longitude: $0.longitude) }
        return Map(interactionModes: [.pan, .zoom]) {
            MapPolyline(coordinates: route).stroke(.coral, lineWidth: 3)
            ForEach(viewModel.airports) { spot in
                if let latitude = spot.airport.latitude, let longitude = spot.airport.longitude {
                    Annotation(spot.airport.code,
                               coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude)) {
                        weatherButton(spot)
                    }
                }
            }
            if let last = positions.last {
                Annotation(pass.flightNumber, coordinate: route[route.count - 1]) {
                    Image(.icPlane)
                        .renderingMode(.template)
                        .foregroundStyle(.accentText)
                        // The drawing points east; headings count from north.
                        .rotationEffect(.degrees(Double((last.heading ?? 90) - 90)))
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .frame(height: 300)
        .clipShape(.rect(cornerRadius: 20))
    }

    /// A weather symbol on the map, which opens that airport's weather.
    ///
    /// - Parameter spot: The airport and its weather.
    /// - Returns: The button.
    private func weatherButton(_ spot: AirportWeather) -> some View {
        Button { shownWeather = spot } label: {
            Image(systemName: spot.weather?.symbol ?? "questionmark")
                .symbolRenderingMode(.multicolor)
                .resizable()
                .scaledToFit()
                .foregroundStyle(.pureWhite)
                .frame(width: 24, height: 24)
                .frame(width: 44, height: 44)
                .background(.midnightBlack, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Weather at \(spot.airport.code)")
    }

    /// How much of the way is flown, and the time left.
    ///
    /// - Parameters:
    ///   - progress: The part flown, from 0 to 100.
    ///   - eta: When it lands, if known.
    /// - Returns: The bar and its labels.
    private func progressBar(_ progress: Int, eta: Date?) -> some View {
        VStack(spacing: 8) {
            ProgressView(value: Double(min(max(progress, 0), 100)), total: 100).tint(.accentText)
            HStack {
                Text("\(progress)% flown")
                Spacer()
                if let eta, eta > .now {
                    let left = Int(eta.timeIntervalSinceNow / 60)
                    Text("\(left / 60)h \(left % 60)m to go")
                }
            }
            .font(.monoRegular(11))
            .foregroundStyle(.textSecondary)
        }
    }

    /// A small card with one number.
    ///
    /// - Parameters:
    ///   - label: What the number is.
    ///   - value: The number, with its unit.
    /// - Returns: The card.
    private func tile(_ label: LocalizedStringKey, _ value: String) -> some View {
        card(label) {
            Text(verbatim: value)
                .font(.mono(20))
                .foregroundStyle(.accentText)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .combine)
    }

    /// A card with a label over its content.
    ///
    /// - Parameters:
    ///   - label: The label.
    ///   - content: What goes under it.
    /// - Returns: The card.
    private func card(_ label: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.monoRegular(10)).foregroundStyle(.textSecondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
    }

    /// Names a flight's state.
    ///
    /// - Parameter state: The state.
    /// - Returns: Its name.
    private func name(_ state: FlightStatus.State) -> LocalizedStringKey {
        switch state {
        case .scheduled: "SCHEDULED"
        case .enroute: "IN FLIGHT"
        case .landed: "LANDED"
        case .cancelled: "CANCELLED"
        }
    }
}

/// The height flown so far, left to right.
private struct AltitudeProfile: Shape {
    let heights: [Int]

    /// Draws the plane's height over the flight, with the highest point at the top.
    ///
    /// - Parameter rect: The space to draw in.
    /// - Returns: The line.
    func path(in rect: CGRect) -> Path {
        let top = Double(max(heights.max() ?? 1, 1))
        var path = Path()
        for (index, height) in heights.enumerated() {
            let point = CGPoint(x: rect.minX + rect.width * Double(index) / Double(max(heights.count - 1, 1)),
                                y: rect.maxY - rect.height * Double(max(height, 0)) / top)
            index == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        return path
    }
}

#if DEBUG
#Preview("Nerd stats", traits: .vuelo) {
    NavigationStack {
        NerdStatsView(viewModel: FlightViewModel(pass: Pass.samples()[0],
                                                 tracker: FlightTracker(source: SampleFlightStatusSource(),
                                                                        weather: .sample())))
    }
}
#endif
