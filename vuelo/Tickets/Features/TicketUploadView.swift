#if os(iOS)
import SwiftUI

enum UploadStage { case upload, reading, ready }

/// The first step of adding a ticket: the pass art, what to do, and the buttons at the foot.
struct TicketUploadView: View {
    let stage: UploadStage
    let problem: String?
    let hasMore: Bool
    let onUpload: () -> Void
    let onStop: () -> Void
    let onContinue: () -> Void
    let onManual: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            Spacer().frame(height: 56)
            UploadArt(stage: stage)
            Spacer()
            VStack(spacing: 8) {
                Text(heading).font(.title2.bold())
                Text(message)
                if let problem {
                    Text(problem).font(.subheadline).foregroundStyle(Theme.danger).accessibilityIdentifier("uploadError")
                }
            }
            .multilineTextAlignment(.center)
            .foregroundStyle(Theme.ink)
            Spacer()
            Label { Text("Read on this device.") } icon: { AppIcon("ic_lock", size: 16) }
                .font(.caption)
                .foregroundStyle(Theme.muted)
            Link("Privacy Policy", destination: URL(string: "https://www.vuelo.space/privacy")!)
                .font(.caption.bold())
                .tint(Theme.primary)
                .padding(.vertical, 10)
            Button(action, action: stage == .upload ? onUpload : stage == .reading ? onStop : onContinue)
                .buttonStyle(PrimaryButtonStyle())
            Button("Add manually", action: onManual)
                .tint(Theme.primary)
                .padding(.vertical, 12)
                .opacity(stage == .upload ? 1 : 0)
                .disabled(stage != .upload)
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 4)
    }

    private var heading: String {
        switch stage {
        case .upload: "Upload your boarding pass"
        case .reading: "Reading your boarding pass…"
        case .ready: "Pass ready"
        }
    }

    private var message: String {
        switch stage {
        case .upload: "Choose a screenshot, photo or PDF that shows the barcode"
        case .reading: ""
        case .ready: hasMore ? "This file has more than one pass. The first one was read: check the details."
                             : "Add the times, then check the details."
        }
    }

    private var action: String {
        switch stage {
        case .upload: "Upload pass"
        case .reading: "Cancel"
        case .ready: "Check details"
        }
    }
}

private struct UploadArt: View {
    let stage: UploadStage

    var body: some View {
        let colour = stage == .ready ? Theme.green : Theme.primary
        ZStack {
            RoundedRectangle(cornerRadius: 12)
                .fill(LinearGradient(colors: [colour.opacity(0.7), colour], startPoint: .top, endPoint: .bottom))
                .frame(width: 92, height: 116)
                .shadow(color: colour.opacity(0.35), radius: 14, y: 8)
            if stage == .reading {
                ProgressView().tint(.white)
            } else {
                AppIcon(stage == .ready ? "ic_check" : "ic_boardingpass", size: 44).foregroundStyle(.white)
            }
        }
        .frame(height: 190, alignment: .top)
        .accessibilityHidden(true)
    }
}
#endif
