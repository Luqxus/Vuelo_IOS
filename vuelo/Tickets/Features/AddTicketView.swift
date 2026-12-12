#if os(iOS)
import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Adding starts on the upload step; editing goes straight to the form.
struct AddTicketView: View {
    private enum Step { case upload, reading, ready, form }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    private let editing: Ticket?

    @State private var step: Step
    @State private var draft: TicketDraft
    @State private var problem: String?
    @State private var hasMore = false
    @State private var importing = false
    @State private var scanning = false
    @State private var scanned = false
    @State private var choosing = false
    @State private var pickingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var reading: Task<Void, Never>?

    init(editing: Ticket? = nil) {
        self.editing = editing
        _step = State(initialValue: editing == nil ? .upload : .form)
        _draft = State(initialValue: editing.map(TicketDraft.init(ticket:)) ?? TicketDraft())
    }

    var body: some View {
        NavigationStack {
            content
                .background(Theme.background)
                .navigationTitle(editing == nil ? "Add ticket" : "Edit ticket")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            reading?.cancel()
                            dismiss()
                        } label: { AppIcon("ic_back_arrow") }
                        .accessibilityLabel("Back")
                    }
                    if step == .upload || step == .form {
                        ToolbarItem(placement: .primaryAction) {
                            Button { scanning = true } label: { AppIcon("ic_scan") }
                                .accessibilityLabel("Scan boarding pass")
                        }
                    }
                }
                .safeAreaInset(edge: .bottom) {
                    if step == .form {
                        Button(editing == nil ? "Save ticket" : "Save changes", action: save)
                            .buttonStyle(PrimaryButtonStyle())
                            .padding(16)
                            .background(Theme.background)
                    }
                }
        }
        .tint(Theme.ink)
        .confirmationDialog("Upload pass", isPresented: $choosing) {
            Button("Photo Library") { pickingPhoto = true }
            Button("Files") { importing = true }
        }
        .photosPicker(isPresented: $pickingPhoto, selection: $photo, matching: .images)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.image, .pdf]) { result in
            read { try Self.contents(of: result.get()) }
        }
        .onChange(of: photo) {
            guard let item = photo else { return }
            photo = nil
            read { try await item.loadTransferable(type: Data.self) }
        }
        .fullScreenCover(isPresented: $scanning) {
            ScanView { pass in
                scanning = false
                apply(pass, hasMore: false)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if step == .form {
            TicketForm(draft: $draft, problem: problem, scanned: scanned)
        } else {
            TicketUploadView(
                stage: step == .reading ? .reading : step == .ready ? .ready : .upload,
                problem: problem,
                hasMore: hasMore,
                onUpload: { choosing = true },
                onStop: {
                    reading?.cancel()
                    step = .upload
                },
                onContinue: { step = .form },
                onManual: {
                    problem = nil
                    step = .form
                }
            )
        }
    }

    private func read(_ load: @escaping () async throws -> Data?) {
        step = .reading
        problem = nil
        reading = Task {
            let data = try? await load()
            let result = if let data { await BoardingPassReader.read(data) } else { PassReading.unreadable }
            if Task.isCancelled { return }
            switch result {
            case let .found(pass, more): apply(pass, hasMore: more)
            case .noBarcode: fail("No boarding pass barcode was found. Try another file or add it manually.")
            case .unreadable: fail("That file could not be opened. Try another one.")
            }
        }
    }

    private static func contents(of url: URL) throws -> Data {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try Data(contentsOf: url)
    }

    private func fail(_ message: String) {
        problem = message
        step = .upload
    }

    private func apply(_ pass: BoardingPass, hasMore: Bool) {
        draft.apply(pass)
        scanned = true
        // Scanned over the fields, the pass just fills them
        let wasForm = step == .form
        self.hasMore = hasMore
        step = wasForm ? .form : .ready
    }

    private func save() {
        switch draft.validated(id: editing?.id ?? UUID()) {
        case let .failure(error):
            problem = error.rawValue
        case let .success(ticket):
            if let editing { editing.update(from: ticket) } else { context.insert(ticket) }
            do {
                try context.save()
                dismiss()
            } catch {
                problem = "The ticket could not be saved."
            }
        }
    }
}

#Preview("Add ticket", traits: .vuelo) {
    AddTicketView()
}

#Preview("Edit ticket", traits: .vuelo) {
    AddTicketView(editing: .preview)
}
#endif
