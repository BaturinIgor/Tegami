import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// "Share → Tegami" from Photos, Mail, LINE, Files or Safari. Saves the pages for the app and says how to continue.
/// Share extensions can't open their app, so the app explains the letter the next time it comes to the front.
final class ShareViewController: UIViewController {
    private let model = ShareModel()

    override func viewDidLoad() {
        super.viewDidLoad()
        let host = UIHostingController(rootView: ShareView(model: model) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        })
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        Task { await collect() }
    }

    private func collect() async {
        let providers = (extensionContext?.inputItems as? [NSExtensionItem] ?? []).flatMap { $0.attachments ?? [] }
        let tmp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: tmp) }
        var files: [URL] = []
        for provider in providers where files.count < SharedInbox.maxFiles {
            let type: UTType? = provider.hasItemConformingToTypeIdentifier(UTType.pdf.identifier) ? .pdf
                : provider.hasItemConformingToTypeIdentifier(UTType.image.identifier) ? .image : nil
            guard let type, let file = await copy(provider, type: type, into: tmp) else { continue }
            files.append(file)
        }
        model.state = SharedInbox.save(files) ? .saved : .failed
    }

    /// The provider's file is only valid inside the callback: copy it out there.
    private func copy(_ provider: NSItemProvider, type: UTType, into folder: URL) async -> URL? {
        await withCheckedContinuation { done in
            _ = provider.loadFileRepresentation(for: type, openInPlace: false) { url, _, _ in
                guard let url else { return done.resume(returning: nil) }
                let ext = url.pathExtension.isEmpty ? (type == .pdf ? "pdf" : "jpg") : url.pathExtension
                let target = folder.appendingPathComponent(UUID().uuidString).appendingPathExtension(ext)
                done.resume(returning: (try? FileManager.default.copyItem(at: url, to: target)) == nil ? nil : target)
            }
        }
    }
}

@MainActor @Observable
final class ShareModel {
    enum State { case saving, saved, failed }
    var state = State.saving
}

struct ShareView: View {
    let model: ShareModel
    var close: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            switch model.state {
            case .saving:
                ProgressView()
            case .saved:
                Image(systemName: "checkmark.circle.fill").font(.system(size: 48)).foregroundStyle(.green)
                Text("Added to Tegami").font(.title3.bold())
                Text("Open Tegami to see the explanation.").multilineTextAlignment(.center).foregroundStyle(.secondary)
            case .failed:
                Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 48)).foregroundStyle(.orange)
                Text("Tegami can read photos and PDF files only.").multilineTextAlignment(.center)
            }
            if model.state != .saving {
                Button("Done", action: close).buttonStyle(.borderedProminent).controlSize(.large)
            }
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}
