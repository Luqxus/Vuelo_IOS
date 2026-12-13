import SwiftUI

/// What was read from the barcode, and what the traveller has to add.
struct CheckDetailsView: View {
    @Bindable var viewModel: AddFlightViewModel
    let save: () -> Void

    var body: some View {
        if let pass = Binding($viewModel.draft) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pass read. Fill in what is marked in coral.")
                        .font(.inter(14))
                        .foregroundStyle(.silverMist)
                        .frame(maxWidth: .infinity)
                    ticket(pass.wrappedValue)
                        .padding(.vertical, 8)

                    if !viewModel.unknownAirports.isEmpty {
                        message("\(viewModel.unknownAirports.joined(separator: " and ")) isn't in our airport list. "
                                + "Check your pass.")
                    }

                    section("NEEDED FROM YOU", .coral)
                    box("Confirm date", required: true) {
                        DatePicker("Confirm date", selection: pass.departure, displayedComponents: .date)
                            .labelsHidden()
                            .environment(\.timeZone, TimeZone(identifier: "GMT")!)
                    }
                    HStack(spacing: 8) {
                        timeField("Departs", $viewModel.departs, valid: viewModel.departureMinutes != nil)
                        timeField("Arrives", $viewModel.arrives, valid: viewModel.arrivalMinutes != nil)
                    }

                    section("FROM YOUR PASS · EDITABLE", .sunshine)
                    textField("Passenger", pass.passenger)

                    section("OPTIONAL", .lavender)
                    HStack(spacing: 8) {
                        textField("Terminal", optional(pass.terminal))
                        textField("Gate", optional(pass.gate))
                    }
                    HStack(spacing: 8) {
                        textField("From airport", pass.fromAirport)
                        textField("To airport", pass.toAirport)
                    }
                    options(pass)

                    if viewModel.showsMissing {
                        message("Enter the departure and arrival times, such as 09:15.")
                    }
                    if viewModel.saveFailed {
                        message("We couldn't save this flight. Try again.")
                    }
                    Button("Save flight", action: save)
                        .buttonStyle(FlightButtonStyle())
                        .padding(.top, 8)
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private func ticket(_ pass: Pass) -> some View {
        VStack(spacing: 0) {
            AirlineBand(airline: pass.airline, flight: pass.flightNumber)
            HStack(alignment: .top) {
                end(pass.fromCode, pass.fromCity, .leading)
                Spacer()
                Image(.icPlane).renderingMode(.template).foregroundStyle(.midnightBlack).padding(.top, 14)
                Spacer()
                end(pass.toCode, pass.toCity, .trailing)
            }
            .padding(20)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 16) {
                GridRow {
                    value("DEPARTS", viewModel.departureMinutes == nil ? "--:--" : viewModel.departs, required: true)
                    value("ARRIVES", viewModel.arrivalMinutes == nil ? "--:--" : viewModel.arrives, required: true)
                    value("DATE", PassFormat.day(pass.departure, today: .distantPast), required: true)
                }
                GridRow {
                    value("CLASS", shortClass(pass.seatClass))
                    value("TERMINAL", pass.terminal ?? "–")
                    value("GATE", pass.gate ?? "–")
                }
                GridRow {
                    value("SEAT", pass.seat.isEmpty ? "–" : pass.seat)
                    value("BOOKING", pass.bookingReference.isEmpty ? "–" : pass.bookingReference)
                    value("SEATS", "1")
                }
            }
            .padding(.horizontal, 20)
            TearLine().padding(.vertical, 6)
            Text("SCAN AT THE GATE").font(.monoRegular(10)).foregroundStyle(.steelGray)
            PassBarcodeImage(message: pass.barcode)
                .frame(height: 84)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
            Text("Read from your barcode")
                .font(.inter(11))
                .foregroundStyle(.steelGray)
                .padding(.bottom, 20)
        }
        .background(.pureWhite)
        .clipShape(.rect(cornerRadius: 20))
    }

    private func end(_ code: String, _ city: String, _ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text(code).font(.mono(40)).foregroundStyle(.midnightBlack)
            Text(city).font(.inter(11)).foregroundStyle(.steelGray)
        }
    }

    private func value(_ label: String, _ value: String, required: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.monoRegular(10)).foregroundStyle(required ? Color.coral : .steelGray)
            Text(value).font(.mono(22)).foregroundStyle(required ? Color.coral : .midnightBlack)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }

    private func shortClass(_ name: String) -> String {
        switch name {
        case SeatClass.business: "BUS"
        case SeatClass.first: "FIRST"
        case SeatClass.premiumEconomy: "PREM"
        default: "ECON"
        }
    }

    private func section(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(title).font(.monoRegular(11)).foregroundStyle(.silverMist)
        }
        .padding(.top, 10)
        .accessibilityAddTraits(.isHeader)
    }

    private func box(_ label: String, required: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.inter(11)).foregroundStyle(required ? Color.coral : .silverMist)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.charcoal, in: .rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(required ? Color.coral : .slateBlueGray, lineWidth: required ? 2 : 1)
        }
    }

    private func textField(_ label: String, _ text: Binding<String>) -> some View {
        box(label) {
            TextField(label, text: text, prompt: Text("Add").foregroundStyle(.silverMist))
                .textFieldStyle(.plain)
                .font(.inter(16))
                .foregroundStyle(.pureWhite)
                .autocorrectionDisabled()
                .accessibilityLabel(label)
        }
    }

    private func timeField(_ label: String, _ text: Binding<String>, valid: Bool) -> some View {
        box(label, required: !valid) {
            TextField(label, text: text, prompt: Text("HH:MM").foregroundStyle(.silverMist))
                .textFieldStyle(.plain)
                .font(.inter(16))
                .foregroundStyle(.pureWhite)
                .accessibilityLabel(label)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
        }
    }

    private func options(_ pass: Binding<Pass>) -> some View {
        VStack(spacing: 18) {
            HStack {
                Text("Seat class").font(.mono(14)).foregroundStyle(.pureWhite)
                Spacer()
                Picker("Seat class", selection: pass.seatClass) {
                    ForEach(SeatClass.all, id: \.self) { Text($0) }
                }
                .labelsHidden()
                .tint(.silverMist)
            }
            Toggle(isOn: pass.refundable) {
                Text("Refundable").font(.mono(14)).foregroundStyle(.pureWhite)
                Text("Not shown on your pass").font(.inter(12)).foregroundStyle(.silverMist)
            }
        }
        .padding(14)
        .background(.charcoal, in: .rect(cornerRadius: 16))
        .padding(.top, 8)
    }

    private func message(_ text: String) -> some View {
        Text(text).font(.inter(13)).foregroundStyle(.coral)
    }

    /// An empty field means "not known".
    private func optional(_ value: Binding<String?>) -> Binding<String> {
        Binding(get: { value.wrappedValue ?? "" }, set: { value.wrappedValue = $0.isEmpty ? nil : $0 })
    }
}
