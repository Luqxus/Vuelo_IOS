import SwiftUI

/// What was read from the barcode, and what the traveller has to add.
struct CheckDetailsView: View {
    @Bindable var viewModel: AddFlightViewModel
    let save: () -> Void
    @Environment(\.locale) private var locale

    var body: some View {
        if let pass = Binding($viewModel.draft) {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Pass read. Fill in what is marked in coral.")
                        .font(.inter(14))
                        .foregroundStyle(.textSecondary)
                        .frame(maxWidth: .infinity)
                    ticket(pass.wrappedValue)
                        .padding(.vertical, 8)

                    if !viewModel.unknownAirports.isEmpty {
                        message("\(viewModel.unknownAirports.formatted(.list(type: .and).locale(locale))) isn't in our airport list. Check your pass.")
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

    /// The pass as it will be saved.
    ///
    /// - Parameter pass: The pass.
    /// - Returns: The ticket.
    private func ticket(_ pass: Pass) -> some View {
        VStack(spacing: 0) {
            AirlineBand(airline: pass.airline, flight: pass.flightNumber)
            TicketRoute(pass: pass)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 16) {
                GridRow {
                    TicketValue("DEPARTS", viewModel.departureMinutes == nil ? "--:--" : viewModel.departs, required: true)
                    TicketValue("ARRIVES", viewModel.arrivalMinutes == nil ? "--:--" : viewModel.arrives, required: true)
                    TicketValue("DATE", PassFormat.day(pass.departure, today: .distantPast, locale: locale), required: true)
                }
                GridRow {
                    TicketValue("CLASS", SeatClass.short(pass.seatClass).string(in: locale))
                    TicketValue("TERMINAL", pass.terminal ?? "–")
                    TicketValue("GATE", pass.gate ?? "–")
                }
                GridRow {
                    TicketValue("SEAT", pass.seat.isEmpty ? "–" : pass.seat)
                    TicketValue("BOOKING", pass.bookingReference.isEmpty ? "–" : pass.bookingReference)
                    TicketValue("SEATS", "1")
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

    /// A heading with a coloured dot.
    ///
    /// - Parameters:
    ///   - title: The heading.
    ///   - color: The dot's colour.
    /// - Returns: The heading.
    private func section(_ title: LocalizedStringKey, _ color: Color) -> some View {
        HStack(spacing: 8) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(title).font(.monoRegular(11)).foregroundStyle(.textSecondary)
        }
        .padding(.top, 10)
        .accessibilityAddTraits(.isHeader)
    }

    /// A box around a field, outlined in red when it must be filled in.
    ///
    /// - Parameters:
    ///   - label: What the field is.
    ///   - required: Whether it still has to be filled in.
    ///   - content: The field.
    /// - Returns: The box.
    private func box(_ label: LocalizedStringKey, required: Bool = false, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.inter(11)).foregroundStyle(required ? Color.alertText : .textSecondary)
            content()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.fill.tertiary, in: .rect(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(required ? Color.coral : .hairline, lineWidth: required ? 2 : 1)
        }
    }

    /// A field that can be left empty.
    ///
    /// - Parameters:
    ///   - label: What the field is.
    ///   - text: What is typed in it.
    /// - Returns: The field in its box.
    private func textField(_ label: LocalizedStringKey, _ text: Binding<String>) -> some View {
        box(label) {
            TextField(label, text: text, prompt: Text("Add").foregroundStyle(.textSecondary))
                .textFieldStyle(.plain)
                .font(.inter(16))
                .foregroundStyle(.textPrimary)
                .autocorrectionDisabled()
                .accessibilityLabel(label)
        }
    }

    /// A field for a time, with a number pad.
    ///
    /// - Parameters:
    ///   - label: What the field is.
    ///   - text: What is typed in it.
    ///   - valid: Whether that is a time.
    /// - Returns: The field in its box.
    private func timeField(_ label: LocalizedStringKey, _ text: Binding<String>, valid: Bool) -> some View {
        box(label, required: !valid) {
            TextField(label, text: text, prompt: Text("HH:MM").foregroundStyle(.textSecondary))
                .textFieldStyle(.plain)
                .font(.inter(16))
                .foregroundStyle(.textPrimary)
                .accessibilityLabel(label)
                #if os(iOS)
                .keyboardType(.numberPad)
                #endif
        }
    }

    /// The choices a barcode doesn't settle: the seat class, and whether the ticket is refundable.
    ///
    /// - Parameter pass: The pass to change.
    /// - Returns: The choices.
    private func options(_ pass: Binding<Pass>) -> some View {
        VStack(spacing: 18) {
            HStack {
                Text("Seat class").font(.mono(14)).foregroundStyle(.textPrimary)
                Spacer()
                Picker("Seat class", selection: pass.seatClass) {
                    ForEach(SeatClass.all, id: \.self) { Text(LocalizedStringKey($0)).tag($0) }
                }
                .labelsHidden()
                .tint(.textSecondary)
            }
            Toggle(isOn: pass.refundable) {
                Text("Refundable").font(.mono(14)).foregroundStyle(.textPrimary)
                Text("Not shown on your pass").font(.inter(12)).foregroundStyle(.textSecondary)
            }
        }
        .padding(14)
        .background(.fill.tertiary, in: .rect(cornerRadius: 16))
        .padding(.top, 8)
    }

    /// A line that says what is wrong.
    ///
    /// - Parameter text: The message.
    /// - Returns: The line.
    private func message(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.inter(13)).foregroundStyle(.alertText)
    }

    /// Lets a text field edit a value that may be missing. An empty field means "not known".
    ///
    /// - Parameter value: The value.
    /// - Returns: The value as text.
    private func optional(_ value: Binding<String?>) -> Binding<String> {
        Binding(get: { value.wrappedValue ?? "" }, set: { value.wrappedValue = $0.isEmpty ? nil : $0 })
    }
}
