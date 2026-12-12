#if os(iOS)
import SwiftUI

/// One white ticket-style card, laid out like the ticket itself.
struct TicketForm: View {
    @Binding var draft: TicketDraft
    let problem: String?
    let scanned: Bool
    @State private var picking: Pick?

    private enum Pick: String, Identifiable {
        case date, departs, arrives
        var id: String { rawValue }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if scanned {
                    note("Scanned! Check the details. Fill in or confirm what the barcode could not give, then save.")
                }
                if !draft.locked.isEmpty {
                    Label { Text("Values without an underline come from your boarding pass and can’t be edited.") }
                        icon: { AppIcon("ic_lock", size: 16) }
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                }
                card
                if let barcode = PassBarcode(stored: draft.barcode) { PassBarcodeImage(barcode: barcode) }
                if let problem {
                    Text(problem).font(.subheadline).foregroundStyle(Theme.danger).accessibilityIdentifier("formError")
                }
            }
            .padding(16)
        }
        .scrollDismissesKeyboard(.immediately)
        .sheet(item: $picking) { pickerSheet($0) }
    }

    private var card: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 20) {
                pickerField("Date", draft.date?.text("d MMM yyyy"), placeholder: "Select date", .date,
                            locked: draft.locked.contains(.date))
                    .frame(minWidth: 120)
                pickerField("Departs", draft.departs?.text("HH:mm"), placeholder: "HH:mm", .departs)
                pickerField("Arrives", draft.arrives?.text("HH:mm"), placeholder: "HH:mm", .arrives)
            }
            HStack(spacing: 4) {
                code($draft.fromCode, .from, "From code").frame(width: 100)
                DashedLine()
                PlaneIcon(size: 30)
                DashedLine()
                code($draft.toCode, .to, "To code").frame(width: 100)
            }
            HStack(spacing: 20) {
                field("City", $draft.fromCity, id: "From city")
                field("City", $draft.toCity, id: "To city", alignment: .trailing)
            }

            heading("Passengers")
            ForEach($draft.passengers) { $passenger in
                HStack(spacing: 20) {
                    field("Name", $passenger.name)
                    field("Seat", $passenger.seat).frame(width: 90).textInputAutocapitalization(.characters)
                    if draft.passengers.count > 1 {
                        Button { draft.passengers.removeAll { $0.id == passenger.id } } label: { AppIcon("ic_bin", size: 20) }
                            .accessibilityLabel("Remove passenger")
                            .tint(Theme.danger)
                    }
                }
            }
            Button("+ Add passenger") { draft.passengers.append(PassengerField()) }.tint(Theme.primary)

            HStack(spacing: 20) {
                field("Flight number", $draft.flightNumber, locked: .flight).textInputAutocapitalization(.characters)
                field("Airline", $draft.airline, locked: .airline)
            }
            if draft.locked.contains(.flight) {
                note("Operating flight. Your pass may also show a partner airline’s number.")
            }

            heading("Seat class")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SeatClass.all, id: \.self) { seatClass in
                        let selected = seatClass == draft.seatClass
                        Button(seatClass) { draft.seatClass = seatClass }
                            .font(.subheadline)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .foregroundStyle(selected ? Theme.primary : Theme.ink)
                            .background(selected ? Theme.primaryTint : .clear, in: .rect(cornerRadius: 8))
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(selected ? .clear : Theme.outline))
                            .accessibilityAddTraits(selected ? .isSelected : [])
                    }
                }
                .padding(1)
            }
            Toggle("Refundable", isOn: $draft.refundable).tint(Theme.primary).foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
        .background(Theme.surface, in: .rect(cornerRadius: 28))
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.caption).foregroundStyle(Theme.muted)
    }

    private func heading(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Theme.muted).padding(.top, 8)
    }

    /// A label over a value on an underline; a locked value has none.
    private func underlined<Content: View>(_ label: String, alignment: HorizontalAlignment, locked: Bool,
                                           @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(label).font(.footnote).foregroundStyle(Theme.muted)
            content().foregroundStyle(Theme.ink)
            Rectangle().fill(locked ? .clear : Theme.outline).frame(height: 1)
        }
    }

    private func field(_ label: String, _ text: Binding<String>, id: String? = nil, locked: LockedField? = nil,
                       alignment: HorizontalAlignment = .leading) -> some View {
        let isLocked = locked.map(draft.locked.contains) ?? false
        return underlined(label, alignment: alignment, locked: isLocked) {
            TextField("", text: text)
                .multilineTextAlignment(alignment == .trailing ? .trailing : .leading)
                .autocorrectionDisabled()
                .disabled(isLocked)
                .accessibilityLabel(id ?? label)
                .accessibilityIdentifier(id ?? label)
        }
    }

    private func code(_ text: Binding<String>, _ locked: LockedField, _ id: String) -> some View {
        let isLocked = draft.locked.contains(locked)
        return underlined("Code", alignment: locked == .to ? .trailing : .leading, locked: isLocked) {
            TextField("", text: text)
                .font(.system(size: 36))
                .multilineTextAlignment(locked == .to ? .trailing : .leading)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .disabled(isLocked)
                .accessibilityLabel(id)
                .accessibilityIdentifier(id)
        }
    }

    private func pickerField(_ label: String, _ value: String?, placeholder: String, _ pick: Pick, locked: Bool = false) -> some View {
        underlined(label, alignment: .leading, locked: locked) {
            Button { picking = pick } label: {
                Text(value ?? placeholder)
                    .foregroundStyle(value == nil ? Theme.muted : Theme.ink)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .disabled(locked)
            .accessibilityIdentifier(label)
        }
    }

    /// Nothing is filled in until "Done": a time left at a default would look real.
    private func pickerSheet(_ pick: Pick) -> some View {
        let noon = Calendar.utc.date(from: DateComponents(year: 2000, month: 1, day: 1, hour: 12))!
        let initial = switch pick {
        case .date: draft.date ?? Calendar.utc.startOfDay(for: .now)
        case .departs: draft.departs ?? noon
        case .arrives: draft.arrives ?? noon
        }
        return PickerSheet(isDate: pick == .date, initial: initial) { picked in
            switch pick {
            case .date: draft.date = picked
            case .departs: draft.departs = picked
            case .arrives: draft.arrives = picked
            }
            picking = nil
        }
    }
}

private struct PickerSheet: View {
    let isDate: Bool
    let onDone: (Date) -> Void
    @State private var value: Date

    init(isDate: Bool, initial: Date, onDone: @escaping (Date) -> Void) {
        self.isDate = isDate
        self.onDone = onDone
        _value = State(initialValue: initial)
    }

    var body: some View {
        VStack {
            Group {
                if isDate {
                    DatePicker("Date", selection: $value, displayedComponents: .date).datePickerStyle(.graphical)
                } else {
                    DatePicker("Time", selection: $value, displayedComponents: .hourAndMinute).datePickerStyle(.wheel)
                }
            }
            .labelsHidden()
            .environment(\.timeZone, .gmt)
            .environment(\.locale, Locale(identifier: "en_GB"))
            Button("Done") { onDone(value) }.buttonStyle(PrimaryButtonStyle())
        }
        .padding()
        .tint(Theme.primary)
        .presentationDetents([isDate ? .large : .medium])
    }
}
#endif
