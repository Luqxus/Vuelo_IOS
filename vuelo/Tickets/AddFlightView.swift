import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct AddFlightView: View {
    @State private var viewModel: AddFlightViewModel
    @State private var choosesSource = false
    @State private var picksPhoto = false
    @State private var picksFile = false
    @State private var photo: PhotosPickerItem?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(viewModel: AddFlightViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            Group {
                switch viewModel.step {
                case .start: start
                case .scanning: ScanPassView(found: { viewModel.read(codes: [$0]) }, upload: upload)
                case .details:
                    CheckDetailsView(viewModel: viewModel) {
                        if viewModel.save() { dismiss() }
                    }
                case .noPass: noPass
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            // The same top bar as the settings screens.
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.mono(15, relativeTo: .headline))
                        .foregroundStyle(.pureWhite)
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
                                .foregroundStyle(.sunshine)
                        }
                        .accessibilityLabel("Scan again")
                    }
                }
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        .tint(.pureWhite)
        // Half height would squash the ticket and hide what to do.
        .presentationDetents([.large])
        .preferredColorScheme(.dark)
        .overlay { if viewModel.isReading { ProgressView().controlSize(.large) } }
        .confirmationDialog("Upload pass", isPresented: $choosesSource) {
            Button("Choose a photo") { picksPhoto = true }
            Button("Choose a file") { picksFile = true }
        }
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

    private func upload() {
        if let file = viewModel.presetUpload {
            Task { await viewModel.read(file: file) }
        } else {
            choosesSource = true
        }
    }

    private var title: LocalizedStringKey {
        switch viewModel.step {
        case .start, .noPass: "Add flight"
        case .scanning: "Scan pass"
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
                        .foregroundStyle(.pureWhite)
                    Text("A screenshot, photo or PDF that shows the barcode")
                        .font(.inter(16))
                        .foregroundStyle(.silverMist)
                    Text("Read on this device.")
                        .font(.inter(14))
                        .foregroundStyle(.silverMist)
                        .padding(.top, 8)
                }
                .multilineTextAlignment(.center)
                .padding(24)
            }
            VStack(spacing: 12) {
                Button("Upload pass", action: upload).buttonStyle(FlightButtonStyle())
                Button("Scan pass", action: viewModel.scan).buttonStyle(FlightButtonStyle(outlined: true))
            }
            .padding(24)
        }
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
            TearLine()
            VStack(spacing: 14) {
                Image(.icScan).renderingMode(.template).foregroundStyle(.midnightBlack)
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
                .foregroundStyle(.silverMist)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
                .padding(.top, 34)
            Spacer()
            VStack(spacing: 12) {
                Button("Upload another file", action: upload).buttonStyle(FlightButtonStyle())
                Button("Rescan pass", action: viewModel.scan).buttonStyle(FlightButtonStyle(outlined: true))
            }
            .padding(24)
        }
    }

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
