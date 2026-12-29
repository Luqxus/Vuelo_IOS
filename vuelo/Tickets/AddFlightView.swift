import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct AddFlightView: View {
    @State private var viewModel: AddFlightViewModel
    @State private var picksPhoto = false
    @State private var picksFile = false
    @State private var photo: PhotosPickerItem?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(viewModel: AddFlightViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            Group {
                switch viewModel.step {
                case .start: start
                case .details:
                    CheckDetailsView(viewModel: viewModel) {
                        if viewModel.save() { dismiss() }
                    }
                case .noPass: noPass
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .safeAreaInset(edge: .bottom, alignment: .trailing) {
                if viewModel.step == .start || viewModel.step == .noPass { passActions }
            }
            .boardSheetBackground()
            // The same top bar as the settings screens.
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.mono(15, relativeTo: .headline))
                        .foregroundStyle(.textPrimary)
                        .accessibilityAddTraits(.isHeader)
                }
                ToolbarItem(placement: .cancellationAction) {
                    if viewModel.step == .start {
                        Button(role: .close) { dismiss() }
                    } else {
                        Button("Back", systemImage: "chevron.left") { viewModel.back() }
                    }
                }
                if viewModel.step == .details {
                    ToolbarItem(placement: .primaryAction) {
                        Button(action: viewModel.scan) {
                            Image(.icScan).renderingMode(.template).resizable().scaledToFit()
                                .frame(width: 22, height: 22)
                                .foregroundStyle(.accentText)
                        }
                        .accessibilityLabel("Scan again")
                    }
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(.textPrimary)
        .sheet(isPresented: $viewModel.isScanning) { scanner }
        // Half height would squash the ticket and hide what to do.
        .presentationDetents([.large])
        .overlay { if viewModel.isReading { ProgressView().controlSize(.large) } }
        .photosPicker(isPresented: $picksPhoto, selection: $photo, matching: .images)
        .onChange(of: photo) { _, item in
            guard let item else { return }
            photo = nil
            Task { await viewModel.read(file: try? await item.loadTransferable(type: Data.self)) }
        }
        .fileImporter(isPresented: $picksFile, allowedContentTypes: [.image, .pdf]) { result in
            guard case .success(let url) = result else { return }
            let allowed = url.startAccessingSecurityScopedResource()
            defer { if allowed { url.stopAccessingSecurityScopedResource() } }
            let data = try? Data(contentsOf: url)
            Task { await viewModel.read(file: data) }
        }
    }

    private var scanner: some View {
        ClosableSheet {
            ScanPassView(found: { viewModel.read(codes: [$0]) },
                         captured: { data in Task { await viewModel.read(file: data) } })
                .toolbar {
                    ToolbarItem(placement: .principal) {
                        Text("Scan pass")
                            .font(.mono(15, relativeTo: .headline))
                            .foregroundStyle(.textPrimary)
                            .accessibilityAddTraits(.isHeader)
                    }
                }
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
        }
    }

    /// Apple's menu of places to upload from, opening from the control. A preset picture skips it.
    ///
    /// - Parameter label: What the control looks like.
    /// - Returns: The control.
    @ViewBuilder private func uploading(@ViewBuilder label: () -> some View) -> some View {
        if let file = viewModel.presetUpload {
            Button {
                Task { await viewModel.read(file: file) }
            } label: { label() }
        } else {
            Menu {
                Button("Choose a photo", systemImage: "photo") { picksPhoto = true }
                Button("Choose a file", systemImage: "folder") { picksFile = true }
            } label: { label() }
            .menuOrder(.fixed)
        }
    }

    private var title: LocalizedStringKey {
        switch viewModel.step {
        case .start, .noPass: "Add flight"
        case .details: "Check details"
        }
    }

    private var start: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 12) {
                    blankTicket.padding(.bottom, 20)
                    Text("Upload your boarding pass")
                        .font(.mono(18))
                        .foregroundStyle(.textPrimary)
                    Text("A screenshot, photo or PDF that shows the barcode")
                        .font(.inter(14))
                        .foregroundStyle(.textSecondary)
                }
                .multilineTextAlignment(.center)
                .padding(24)
            }
        }
    }

    /// Upload and scan in one glass capsule. Drawn here because a toolbar keeps its own height.
    private var passActions: some View {
        let again = viewModel.step == .noPass
        return HStack(spacing: 0) {
            uploading { passIcon(.icUpload) }
                .accessibilityLabel(again ? "Upload another file" : "Upload pass")
            Button(action: viewModel.scan) { passIcon(.icScan) }
                .accessibilityLabel(again ? "Rescan pass" : "Scan pass")
        }
        .buttonStyle(.plain)
        .foregroundStyle(.textPrimary)
        .padding(.horizontal, 8)
        .glassEffect(.regular.interactive(), in: .capsule)
        .padding(.trailing, 24)
        .padding(.bottom, 8)
    }

    /// An icon in the row of ways to add a pass.
    ///
    /// - Parameter icon: The image.
    /// - Returns: The icon, with room around it to tap.
    private func passIcon(_ icon: ImageResource) -> some View {
        Image(icon).renderingMode(.template).resizable().scaledToFit()
            .frame(width: 32, height: 32)
            .frame(width: 72, height: 64)
            .contentShape(.rect)
    }

    private var blankTicket: some View {
        VStack(spacing: 0) {
            AirlineBand(airline: "Vuelo Air", flight: "– – –")
            HStack {
                Text("– – –")
                Spacer()
                Image(.icPlane).renderingMode(.template)
                Spacer()
                Text("– – –")
            }
            .font(.mono(36))
            .foregroundStyle(.midnightBlack)
            .padding([.horizontal, .top], 20)
            HStack {
                Text("From")
                Spacer()
                Text("To")
            }
            .font(.inter(12))
            .foregroundStyle(.steelGray)
            .padding(.horizontal, 20)
            .padding(.vertical, 6)
            // The fields a pass fills in, still empty.
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 14) {
                GridRow {
                    TicketValue("DEPARTS", "--:--")
                    TicketValue("ARRIVES", "--:--")
                    TicketValue("DATE", "–")
                }
                GridRow {
                    TicketValue("BOARDS", "--:--")
                    TicketValue("GATE", "–")
                    TicketValue("SEAT", "–")
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 6)
            TearLine()
            VStack(spacing: 14) {
                Text("YOUR BARCODE").font(.mono(10)).foregroundStyle(.steelGray)
            }
            .frame(maxWidth: .infinity, minHeight: 95)
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(.silverMist, style: StrokeStyle(lineWidth: 1, dash: [11, 11]))
            }
            .padding(20)
        }
        .background(.pureWhite)
        .clipShape(.rect(cornerRadius: 20))
        .accessibilityHidden(true)
    }

    private var noPass: some View {
        VStack(spacing: 11) {
            flaps("NO", tone: .coral).padding(.top, 48)
            flaps("PASS", tone: .coralInk)
            Text("We could not read a boarding pass barcode. Make sure the whole barcode is visible and sharp.")
                .font(.inter(16))
                .foregroundStyle(.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 34)
            Spacer()
        }
    }

    /// A word on split flaps, read out as a whole.
    ///
    /// - Parameters:
    ///   - resource: The word.
    ///   - tone: The flaps' colours.
    /// - Returns: One flap for each letter.
    private func flaps(_ resource: LocalizedStringResource, tone: SplitFlap.Tone) -> some View {
        let word = resource.string(in: locale)
        return HStack(spacing: 6) {
            ForEach(Array(word.enumerated()), id: \.offset) { _, character in
                SplitFlap(character: character, tone: tone, width: 62, height: 93, fontSize: 48)
                    .frame(maxWidth: 62)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(word)
    }
}

#if DEBUG
#Preview("Add flight", traits: .vuelo) {
    AddFlightView(viewModel: AddFlightViewModel(reader: VisionBarcodeReader()) { _ in })
}

#Preview("No pass", traits: .vuelo) {
    let viewModel = AddFlightViewModel(reader: VisionBarcodeReader()) { _ in }
    viewModel.read(codes: [])
    return AddFlightView(viewModel: viewModel)
}

#Preview("Check details", traits: .vuelo) {
    let viewModel = AddFlightViewModel(reader: VisionBarcodeReader()) { _ in }
    viewModel.read(codes: [Pass.samples()[0].barcode])
    return AddFlightView(viewModel: viewModel)
}
#endif
