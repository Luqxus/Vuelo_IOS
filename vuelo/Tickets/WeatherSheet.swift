import SwiftUI

/// The weather at one airport, when you take off from it or land there.
struct WeatherSheet: View {
    let spot: AirportWeather
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    private var departing: Bool { spot.end == .departure }

    var body: some View {
        NavigationStack {
            content
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text(departing ? "TAKE-OFF · \(spot.airport.code)" : "LANDING · \(spot.airport.code)")
                            .font(.mono(15, relativeTo: .headline))
                    }
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .close) { dismiss() }
                    }
                }
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
        }
        // The system's own sheet: its glass, corners and heights.
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(verbatim: spot.airport.name)
                    .font(.mono(18, relativeTo: .headline))
                    .foregroundStyle(.pureWhite)
                    .accessibilityAddTraits(.isHeader)
                switch spot.report {
                case .known(let weather): report(weather)
                case .notYet: message("The forecast appears two weeks before your flight.")
                case .unavailable: message("No weather for this airport right now.")
                }
                if !spot.week.isEmpty { outlook }
                Link("Weather data by Open-Meteo.com", destination: URL(string: "https://open-meteo.com/")!)
                    .font(.inter(12))
                    .foregroundStyle(.silverMist)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .padding(.top, 8)
            }
            .padding(.horizontal, 24)
            .padding(.top, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    @ViewBuilder private func report(_ weather: Weather) -> some View {
        HStack {
            Text(verbatim: degrees(weather.temperature))
                .font(.mono(48, relativeTo: .largeTitle))
                .foregroundStyle(.sunshine)
            Spacer()
            Image(systemName: weather.symbol)
                .symbolRenderingMode(.multicolor)
                .resizable()
                .scaledToFit()
                .foregroundStyle(.pureWhite)
                .frame(width: 40, height: 40)
                .accessibilityHidden(true)
        }
        .padding(.top, 20)
        Text(weather.summary)
            .font(.inter(15, relativeTo: .subheadline))
            .foregroundStyle(.pureWhite)
        Text("Feels like \(degrees(weather.feelsLike))")
            .font(.inter(12, relativeTo: .caption))
            .foregroundStyle(.silverMist)
            .padding(.top, 6)
        LazyVGrid(columns: [GridItem(spacing: 12), GridItem(spacing: 12)], spacing: 12) {
            tile("WIND", weather.windSpeed.rounded() == 0 ? Text("Calm")
                 : Text(verbatim: "\(weather.windDirection)° \(Int(weather.windSpeed.rounded())) kt"))
            tile("VISIBILITY", Text(verbatim: weather.visibility.map { "\(Int(($0 / 1_000).rounded())) km" } ?? "–"))
            tile("CLOUD", weather.cloudCover == 0 ? Text("None") : Text(verbatim: "\(weather.cloudCover)%"))
            tile("PRESSURE", Text(verbatim: "\(Int(weather.pressure.rounded())) hPa"))
        }
        .padding(.top, 20)
        Text(caption(weather))
            .font(.monoRegular(11))
            .foregroundStyle(.silverMist)
            .padding(.top, 20)
    }

    private var outlook: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("NEXT 7 DAYS")
                .font(.monoRegular(10))
                .foregroundStyle(.silverMist)
                .accessibilityAddTraits(.isHeader)
                .padding(.bottom, 4)
            ForEach(spot.week) { day in
                HStack {
                    Text(verbatim: weekday(day.date))
                        .font(.inter(15, relativeTo: .subheadline))
                        .foregroundStyle(.pureWhite)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: day.symbol)
                        .symbolRenderingMode(.multicolor)
                        .font(.title3)
                        .foregroundStyle(.pureWhite)
                        .frame(width: 44)
                        .accessibilityHidden(true)
                    Text(verbatim: "\(degrees(day.low))  /  \(degrees(day.high))")
                        .font(.mono(14))
                        .foregroundStyle(.pureWhite)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .frame(minHeight: 40)
                .accessibilityElement(children: .combine)
            }
        }
        .padding(.top, 24)
    }

    /// "Mon 14", on the airport's own calendar.
    private func weekday(_ date: Date) -> String {
        var style = Date.FormatStyle(locale: locale).weekday(.abbreviated).day()
        style.timeZone = .gmt
        return date.formatted(style)
    }

    private func caption(_ weather: Weather) -> LocalizedStringKey {
        let time = PassFormat.time(spot.time)
        return switch (departing, weather.isForecast) {
        case (true, true): "Forecast for \(time) local, your take-off"
        case (true, false): "Weather at \(time) local, at take-off"
        case (false, true): "Forecast for \(time) local, your landing"
        case (false, false): "Weather at \(time) local, at landing"
        }
    }

    private func degrees(_ value: Double) -> String {
        // A minus sign rather than a hyphen, and never "−0".
        let whole = Int(value.rounded())
        return (whole < 0 ? "−" : "") + "\(abs(whole))°C"
    }

    private func tile(_ label: LocalizedStringKey, _ value: Text) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.monoRegular(10)).foregroundStyle(.silverMist)
            value
                .font(.mono(18))
                .foregroundStyle(.pureWhite)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .accessibilityElement(children: .combine)
    }

    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.inter(14, relativeTo: .subheadline))
            .foregroundStyle(.silverMist)
            .padding(.top, 24)
    }
}

#if DEBUG
#Preview("Departure weather", traits: .vuelo) {
    Color.black.sheet(isPresented: .constant(true)) {
        WeatherSheet(spot: AirportWeather(
            end: .departure,
            airport: Airport(code: "LHR", name: "London Heathrow", country: "GB"),
            time: .now,
            report: .known(Weather(temperature: 9, feelsLike: 6, code: 61, isDay: true, windDirection: 240,
                                   windSpeed: 14, visibility: 8_000, cloudCover: 90, pressure: 1_009,
                                   isForecast: false))))
    }
}
#endif
