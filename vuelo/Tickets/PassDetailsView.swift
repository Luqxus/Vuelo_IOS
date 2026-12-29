import CoreTransferable
import SwiftUI
import UniformTypeIdentifiers
#if os(iOS)
import EventKit
import EventKitUI
#endif

/// The ticket as a PNG, for saving to Files and sharing.
struct PassPicture: Transferable {
    let png: Data

    static var transferRepresentation: some TransferRepresentation {
        DataRepresentation(exportedContentType: .png) { $0.png }
    }
}

/// One boarding pass, with what can be done with it.
struct PassDetailsView: View {
    @State private var viewModel: PassDetailsViewModel
    @State private var picture: PassPicture?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale

    init(viewModel: PassDetailsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    private var pass: Pass { viewModel.pass }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                PassTicket(pass: pass, isExpired: viewModel.isExpired)
                if viewModel.deleteFailed {
                    Text("Couldn't delete this pass. Try again.")
                        .font(.inter(13))
                        .foregroundStyle(.alertText)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
        }
        .background(.screenBackground)
        // The ticket has fixed columns, so larger text would be cut off.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("BOARDING PASS")
                    .font(.mono(15, relativeTo: .headline))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .foregroundStyle(.textPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            actions
        }
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .sheet(item: $viewModel.screen) { screen in
            ClosableSheet {
                switch screen {
                case .flight: FlightDetailsView(viewModel: viewModel.flight())
                case .stats: NerdStatsView(viewModel: viewModel.flight())
                }
            }
        }
        .task(id: locale) { picture = render() }
        .fileExporter(isPresented: $viewModel.isSaving, item: picture, contentTypes: [.png],
                      defaultFilename: pass.flightNumber) { _ in }
        .confirmationDialog("Delete this pass?", isPresented: $viewModel.isConfirmingDelete, titleVisibility: .visible) {
            Button("Delete pass", role: .destructive) {
                if viewModel.delete() { dismiss() }
            }
            .accessibilityIdentifier("confirmDelete")
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("It will be removed from this phone and your account.")
        }
        #if os(iOS)
        .sheet(isPresented: $viewModel.isAddingToCalendar) {
            CalendarEventEditor(event: viewModel.event).ignoresSafeArea()
        }
        #endif
    }

    #if os(iOS)
    private static let bottom = ToolbarItemPlacement.bottomBar
    #else
    private static let bottom = ToolbarItemPlacement.primaryAction
    #endif

    /// The system draws the glass: Download alone on the left, the two screens in one pill on
    /// the right, and the menu up top.
    @ToolbarContentBuilder private var actions: some ToolbarContent {
        ToolbarItem(placement: Self.bottom) {
            Button { viewModel.isSaving = true } label: { icon(.icDownload) }
                .disabled(picture == nil)
                .accessibilityLabel("Download")
        }
        ToolbarSpacer(.flexible, placement: Self.bottom)
        ToolbarItemGroup(placement: Self.bottom) {
            Button { viewModel.screen = .flight } label: { icon(.icPlane) }
                .accessibilityLabel("Flight details")
            Button { viewModel.screen = .stats } label: { icon(.icNerd) }
                .accessibilityLabel("Nerd stats")
        }
        if !viewModel.isExpired {
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    if let picture {
                        ShareLink(item: picture, preview: SharePreview(pass.flightNumber, image: picture)) {
                            Label("Share", systemImage: "square.and.arrow.up")
                        }
                    }
                    #if os(iOS)
                    Button("Add to calendar", systemImage: "calendar.badge.plus") { viewModel.isAddingToCalendar = true }
                    #endif
                    Divider()
                    Button("Delete pass", systemImage: "trash", role: .destructive) { viewModel.isConfirmingDelete = true }
                } label: {
                    icon(.icVertMenu)
                }
                .accessibilityLabel("More options")
            }
        }
    }

    /// An icon for one of the screen's buttons.
    ///
    /// - Parameter image: The image.
    /// - Returns: The icon.
    private func icon(_ image: ImageResource) -> some View {
        Image(image).renderingMode(.template).resizable().scaledToFit().frame(width: 22, height: 22)
    }

    /// Draws the ticket as a picture, for sharing.
    ///
    /// - Returns: The picture, or nil if it can't be drawn.
    private func render() -> PassPicture? {
        let renderer = ImageRenderer(content: PassTicket(pass: pass, isExpired: viewModel.isExpired)
            .frame(width: 342)
            .padding(16)
            .background(.screenBackground)
            .environment(\.locale, locale)
            .environment(\.colorScheme, .dark))
        renderer.scale = 3
        #if os(iOS)
        return renderer.uiImage?.pngData().map(PassPicture.init)
        #else
        return renderer.cgImage
            .flatMap { NSBitmapImageRep(cgImage: $0).representation(using: .png, properties: [:]) }
            .map(PassPicture.init)
        #endif
    }
}

#if os(iOS)
/// The system's own new-event sheet. It needs no access to the calendar.
private struct CalendarEventEditor: UIViewControllerRepresentable {
    let event: FlightEvent
    @Environment(\.dismiss) private var dismiss

    /// Makes Apple's screen for a new calendar event, filled in with the flight.
    ///
    /// - Parameter context: Holds the coordinator that hears when it is done.
    /// - Returns: The screen.
    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let draft = EKEvent(eventStore: store)
        draft.title = event.title
        draft.startDate = event.start
        draft.endDate = event.end
        draft.location = event.location
        let editor = EKEventEditViewController()
        editor.eventStore = store
        editor.event = draft
        editor.editViewDelegate = context.coordinator
        return editor
    }

    /// Does nothing: the event is only filled in once.
    ///
    /// - Parameters:
    ///   - editor: Not used.
    ///   - context: Not used.
    func updateUIViewController(_ editor: EKEventEditViewController, context: Context) {}

    /// Makes the object that closes the screen when it is done.
    ///
    /// - Returns: The coordinator.
    func makeCoordinator() -> Coordinator { Coordinator(done: { dismiss() }) }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        private let done: () -> Void

        init(done: @escaping () -> Void) {
            self.done = done
        }

        /// Closes the screen, whether or not the event was saved.
        ///
        /// - Parameters:
        ///   - controller: Not used.
        ///   - action: Not used.
        func eventEditViewController(_ controller: EKEventEditViewController,
                                     didCompleteWith action: EKEventEditViewAction) {
            done()
        }
    }
}
#endif

#if DEBUG
#Preview("Boarding pass", traits: .vuelo) {
    NavigationStack {
        PassDetailsView(viewModel: PassDetailsViewModel(pass: Pass.samples()[0]) { _ in })
    }
}

#Preview("Expired boarding pass", traits: .vuelo) {
    NavigationStack {
        PassDetailsView(viewModel: PassDetailsViewModel(pass: Pass.samples()[0], now: .distantFuture) { _ in })
    }
}
#endif
