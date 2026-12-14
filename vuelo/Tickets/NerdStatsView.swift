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
                        .foregroundStyle(.silverMist)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.top, 120)
                } else {
                    ProgressView().tint(.pureWhite).frame(maxWidth: .infinity).padding(.top, 120)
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
        .background(.midnightBlack)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("NERD STATS")
                    .font(.mono(15, relativeTo: .headline))
                    .foregroundStyle(.pureWhite)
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
                .foregroundStyle(.pureWhite)
            Spacer()
            if let status = viewModel.status {
                Text(name(status.state))
                    .font(.monoRegular(10))
                    .foregroundStyle(status.state == .cancelled ? .coral : Color("Mint"))
                    .padding(.horizontal, 16)
                    .frame(height: 28)
                    .overlay(Capsule().strokeBorder(status.state == .cancelled ? .coral : Color("Mint")))
            }
        }
    }

    @ViewBuilder private func stats(_ status: FlightStatus) -> some View {
        if status.positions.isEmpty {
            Text("Live position appears once the flight takes off.")
                .font(.inter(14, relativeTo: .subheadline))
                .foregroundStyle(.silverMist)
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
                    .stroke(.sunshine, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(height: 64)
                    .accessibilityHidden(true)
            }
        }
        if status.aircraft != nil || status.tail != nil {
            card("AIRCRAFT") {
                Text(verbatim: status.aircraft ?? "–").font(.mono(18)).foregroundStyle(.pureWhite)
                HStack(spacing: 12) {
                    if let tail = status.tail { Text("Tail \(tail)") }
                    if !pass.seat.isEmpty { Text("Seat \(pass.seat)") }
                }
                .font(.inter(13))
                .foregroundStyle(.silverMist)
            }
        }
        Text("Flight data from FlightAware")
            .font(.inter(12))
            .foregroundStyle(.silverMist)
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
                        .foregroundStyle(.sunshine)
                        // The drawing points east; headings count from north.
                        .rotationEffect(.degrees(Double((last.heading ?? 90) - 90)))
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, pointsOfInterest: .excludingAll))
        .environment(\.colorScheme, .dark)
        .frame(height: 300)
        .clipShape(.rect(cornerRadius: 20))
    }

    private func weatherButton(_ spot: AirportWeather) -> some View {
        Button { shownWeather = spot } label: {
            Image(spot.weather?.icon ?? "Weather/NoData")
                .resizable()
                .frame(width: 24, height: 24)
                .frame(width: 44, height: 44)
                .background(.midnightBlack, in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Weather at \(spot.airport.code)")
    }

    private func progressBar(_ progress: Int, eta: Date?) -> some View {
        VStack(spacing: 8) {
            ProgressView(value: Double(min(max(progress, 0), 100)), total: 100).tint(.sunshine)
            HStack {
                Text("\(progress)% flown")
                Spacer()
                if let eta, eta > .now {
                    let left = Int(eta.timeIntervalSinceNow / 60)
                    Text("\(left / 60)h \(left % 60)m to go")
                }
            }
            .font(.monoRegular(11))
            .foregroundStyle(.silverMist)
        }
    }

    private func tile(_ label: LocalizedStringKey, _ value: String) -> some View {
        card(label) {
            Text(verbatim: value)
                .font(.mono(20))
                .foregroundStyle(.sunshine)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .accessibilityElement(children: .combine)
    }

    private func card(_ label: LocalizedStringKey, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.monoRegular(10)).foregroundStyle(.silverMist)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.charcoal, in: .rect(cornerRadius: 12))
    }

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
