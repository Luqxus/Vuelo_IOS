import SwiftUI

/// One line of the flight's timeline. Only what a pass says: no airline's own cut-off times.
nonisolated struct FlightStep: Equatable, Identifiable {
    enum Kind { case boarding, takeOff, land }
    enum Status: Equatable {
        case onTime
        case late(Int)
        case done
        case minutes(Int)
        case hours(Int)
    }

    let kind: Kind
    let time: Date
    let status: Status?

    var id: Kind { kind }

    /// Lists what happens on the day: boarding, take-off and landing.
    ///
    /// - Parameters:
    ///   - pass: The pass.
    ///   - live: The latest about the flight, if known.
    ///   - now: The current time.
    ///   - timeZone: The phone's time zone.
    /// - Returns: The steps, in order.
    static func steps(for pass: Pass, live: FlightStatus? = nil, now: Date,
                      timeZone: TimeZone = .current) -> [FlightStep] {
        // Flight times are the airport's clock kept as GMT, so compare with the phone's clock read the same way.
        let clock = now.addingTimeInterval(TimeInterval(timeZone.secondsFromGMT(for: now)))

        /// Says how long is left until a time.
        ///
        /// - Parameter time: The time, on the airport's clock.
        /// - Returns: Done, or the minutes or hours left. Nil when it is a day or more away.
        func status(_ time: Date) -> Status? {
            let left = Int((time.timeIntervalSince(clock) / 60).rounded(.up))
            return switch left {
            case ...0: .done
            case 1..<100: .minutes(left)
            case 100..<1440: .hours(left / 60)
            default: nil
            }
        }
        var steps: [FlightStep] = []
        if let boarding = pass.boarding {
            steps.append(FlightStep(kind: .boarding, time: boarding, status: status(boarding)))
        }
        guard let live, live.state != .cancelled else {
            steps.append(FlightStep(kind: .takeOff, time: pass.departure, status: status(pass.departure)))
            // Landing is on the other airport's clock, so there is nothing to count down to.
            steps.append(FlightStep(kind: .land, time: pass.arrival, status: nil))
            return steps
        }

        /// Says whether a flight keeps to its times. Under five minutes counts as on time.
        ///
        /// - Parameter delay: The delay in seconds, or nil if it isn't known.
        /// - Returns: On time or late, or nil if it isn't known.
        func punctuality(_ delay: Int?) -> Status? {
            // Under five minutes counts as on time.
            delay.map { $0 < 300 ? .onTime : .late($0 / 60) }
        }
        let airborne = live.state == .enroute || live.state == .landed
        steps.append(FlightStep(kind: .takeOff, time: live.departs ?? pass.departure,
                                status: airborne ? .done : punctuality(live.departureDelay)))
        steps.append(FlightStep(kind: .land, time: live.arrives ?? pass.arrival,
                                status: live.state == .landed ? .done : punctuality(live.arrivalDelay)))
        return steps
    }
}

struct FlightDetailsView: View {
    @State private var viewModel: FlightViewModel

    init(viewModel: FlightViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var pass: Pass { viewModel.pass }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                flaps(pass.fromCode)
                Spacer()
                Image(.icPlane)
                    .renderingMode(.template)
                    .resizable()
                    .frame(width: 24, height: 24)
                    .foregroundStyle(.accentText)
                    .accessibilityHidden(true)
                Spacer()
                flaps(pass.toCode)
            }
            .padding(.horizontal, 24)
            .padding(.top, 20)
            HStack {
                Text(pass.fromCity)
                Spacer()
                Text(pass.toCity)
            }
            .font(.inter(13))
            .foregroundStyle(.textSecondary)
            .lineLimit(1)
            .padding(.horizontal, 24)
            .padding(.top, 10)
            HStack(alignment: .top) {
                fact("TERMINAL", viewModel.terminal ?? "–")
                fact("GATE", viewModel.gate ?? "–", old: viewModel.oldGate)
                fact("SEAT", pass.seat.isEmpty ? "–" : pass.seat)
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            .padding(.bottom, 16)
            notice
            timeline
        }
        .task { await viewModel.load() }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text(verbatim: pass.flightNumber)
                    .font(.mono(15, relativeTo: .headline))
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }

    /// A cancellation, a diversion or a new gate, the worst first.
    @ViewBuilder private var notice: some View {
        if viewModel.status?.state == .cancelled {
            banner("Flight cancelled", "Check with your airline.")
        } else if viewModel.status?.diverted == true {
            banner("Flight diverted", "Check with your airline.")
        } else if let gate = viewModel.status?.gate, let old = viewModel.oldGate {
            banner("Gate changed to \(gate)", "Was \(old)")
        }
    }

    /// A red notice across the ticket.
    ///
    /// - Parameters:
    ///   - title: What happened.
    ///   - detail: What it means for the person.
    /// - Returns: The notice.
    private func banner(_ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title).font(.mono(15))
            Text(detail).font(.inter(12))
        }
        .foregroundStyle(.midnightBlack)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.coral, in: .rect(cornerRadius: 14))
        .padding(.horizontal, 16)
        .padding(.bottom, 12)
        .accessibilityElement(children: .combine)
    }

    private var timeline: some View {
        ScrollView {
            VStack(spacing: 0) {
                HStack {
                    Text("TIME").frame(width: 72, alignment: .leading)
                    Text("STEP")
                    Spacer()
                    Text("STATUS")
                }
                .font(.monoRegular(10))
                .foregroundStyle(.textSecondary)
                .padding(.horizontal, 24)
                .padding(.vertical, 20)
                TimelineView(.periodic(from: .now, by: 30)) { context in
                    VStack(spacing: 0) {
                        ForEach(FlightStep.steps(for: pass, live: viewModel.status, now: context.date)) { step in
                            Rectangle().fill(.hairline).frame(height: 1)
                            row(step)
                        }
                    }
                }
                Group {
                    if let message = viewModel.message {
                        Text(message)
                    } else if viewModel.status != nil {
                        Text("Flight data from FlightAware")
                    }
                }
                .font(.inter(12))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(24)
            }
        }
        .refreshable { await viewModel.load(fresh: true) }
        .background(.fill.tertiary, in: .rect(topLeadingRadius: 28, topTrailingRadius: 28))
        .ignoresSafeArea(edges: .bottom)
    }

    /// One step of the day, with its time and status.
    ///
    /// - Parameter step: The step.
    /// - Returns: The row.
    private func row(_ step: FlightStep) -> some View {
        HStack {
            Text(PassFormat.time(step.time))
                .font(.mono(14))
                .foregroundStyle(.accentText)
                .frame(width: 72, alignment: .leading)
            Text(name(step.kind))
                .font(.inter(14, semibold: true))
                .foregroundStyle(.textPrimary)
            Spacer()
            if let status = step.status { chip(status) }
        }
        .padding(.horizontal, 24)
        .frame(minHeight: 60)
        .accessibilityElement(children: .combine)
    }

    /// Names a step.
    ///
    /// - Parameter kind: Which step.
    /// - Returns: Its name.
    private func name(_ kind: FlightStep.Kind) -> LocalizedStringKey {
        switch kind {
        case .boarding: "Boarding"
        case .takeOff: "Take off"
        case .land: "Land"
        }
    }

    /// A step's status, as a coloured label.
    ///
    /// - Parameter status: The status.
    /// - Returns: The label.
    private func chip(_ status: FlightStep.Status) -> some View {
        let text: Text = switch status {
        case .onTime: Text("ON TIME")
        case .late(let minutes): Text("+\(minutes) MIN")
        case .done: Text("DONE")
        case .minutes(let minutes): Text("\(minutes) MIN")
        case .hours(let hours): Text("\(hours) H")
        }
        return text
            .font(.mono(11))
            .chip(color(status), width: 74)
    }

    /// Picks the colour of a status.
    ///
    /// - Parameter status: The status.
    /// - Returns: The colour.
    private func color(_ status: FlightStep.Status) -> Color {
        switch status {
        case .done, .onTime: Color("Mint")
        case .late: .coral
        case .minutes, .hours: .sunshine
        }
    }

    /// An airport code on split flaps, read out as a whole.
    ///
    /// - Parameter code: The airport's code.
    /// - Returns: One flap for each letter.
    private func flaps(_ code: String) -> some View {
        HStack(spacing: 4) {
            ForEach(Array(code.enumerated()), id: \.offset) { _, character in
                SplitFlap(character: character, tone: .charcoal, width: 44, height: 66, fontSize: 32)
                    .frame(width: 44)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(code)
    }

    /// A large value under its label, such as the gate.
    ///
    /// - Parameters:
    ///   - label: What the value is.
    ///   - value: The value.
    ///   - old: What it was before, shown crossed out, if it changed.
    /// - Returns: The value and its label.
    private func fact(_ label: LocalizedStringKey, _ value: String, old: String? = nil) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.monoRegular(10)).foregroundStyle(.textSecondary)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(value).font(.mono(32)).foregroundStyle(old == nil ? .accentText : .alertText)
                if let old {
                    Text(old).font(.mono(13)).foregroundStyle(.textSecondary).strikethrough()
                }
            }
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Flight details", traits: .vuelo) {
    NavigationStack {
        FlightDetailsView(viewModel: FlightViewModel(pass: Pass.samples()[0],
                                                     tracker: FlightTracker(source: SampleFlightStatusSource())))
    }
}
#endif
