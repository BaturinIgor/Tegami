import SwiftData
import SwiftUI
import VisionKit

struct ScanRequest: Identifiable {
    enum Source: String { case camera, photos, files, share }
    let id = UUID()
    let source: Source
    let pages: [UIImage]
}

/// Camera (or chosen photos) -> confirm pages and language -> explain -> saved letter.
struct ScanFlow: View {
    let request: ScanRequest
    var done: (Letter?) -> Void

    private enum Stage: Equatable {
        case capture, confirm, working, failed(ExplainError), paywall
    }

    @Environment(\.modelContext) private var context
    @AppStorage(ExplainLanguage.storageKey) private var languageCode = ExplainLanguage.current.code
    @AppStorage("privacyNoteSeen") private var privacyNoteSeen = false
    @State private var stage: Stage = .capture
    @State private var pages: [UIImage] = []
    @State private var started = Date()
    private let store = ProStore.shared

    var body: some View {
        NavigationStack {
            content
                .toolbar {
                    if stage != .working {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Cancel") {
                                Analytics.shared.log("scan_cancelled", ["stage": stageName])
                                done(nil)
                            }
                        }
                    }
                }
        }
        .onAppear {
            if #available(iOS 27.0, *), let engine = AppleEngine.selected { AppleExplainer.prewarm(engine) }
            if !request.pages.isEmpty {
                pages = request.pages
                stage = .confirm
            }
        }
        .analyticsScreen("scan")
    }

    private var stageName: String {
        switch stage {
        case .capture: "capture"
        case .confirm: "confirm"
        case .working: "working"
        case .failed: "failed"
        case .paywall: "paywall"
        }
    }

    @ViewBuilder private var content: some View {
        switch stage {
        case .capture:
            if VNDocumentCameraViewController.isSupported {
                DocumentCamera { images in
                    if images.isEmpty { done(nil); return }
                    pages = Array(images.prefix(4))
                    stage = .confirm
                }
                .ignoresSafeArea()
                .toolbar(.hidden, for: .navigationBar)
            } else {
                ContentUnavailableView("Camera not available", systemImage: "camera",
                                       description: Text("Choose photos of the letter instead."))
            }
        case .confirm:
            confirm
        case .working:
            WorkingView(language: ExplainLanguage.find(languageCode)?.nativeName ?? languageCode)
        case .failed(let error):
            failed(error)
        case .paywall:
            PaywallView(source: "scan_limit", embedded: true) { purchased in
                if purchased { Task { await send() } } else { done(nil) }
            }
        }
    }

    private var confirm: some View {
        VStack(spacing: 20) {
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(pages.indices, id: \.self) { i in
                        Image(uiImage: pages[i]).resizable().scaledToFit()
                            .frame(height: 280)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .shadow(radius: 2)
                    }
                }
                .padding(.horizontal)
            }
            Text(pages.count == 1 ? LocalizedStringKey("1 page") : LocalizedStringKey("\(pages.count) pages"))
                .font(.subheadline).foregroundStyle(.secondary)
            Spacer()
            LanguagePickerRow(code: $languageCode)
            if !privacyNoteSeen {
                Label("The photo is sent securely only to explain it and is not stored on our servers. The explanation stays on your iPhone.",
                      systemImage: "lock.shield")
                    .font(.footnote).foregroundStyle(.secondary)
                    .padding(.horizontal)
            }
            Button {
                privacyNoteSeen = true
                Task { await send() }
            } label: {
                Text("Explain this letter").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .padding(.horizontal)
        }
        .padding(.vertical)
        .navigationTitle("Check the photo")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func failed(_ error: ExplainError) -> some View {
        let (title, message): (LocalizedStringKey, LocalizedStringKey) = switch error {
        case .offline: ("No connection", "Check your internet connection and try again. Your free explanation was not used.")
        case .notConfigured: ("Not available in this build", "Scanning needs the App Store version of Tegami.")
        case .fairUse: ("Monthly limit reached", "You've explained 100 letters this month. The limit resets on the 1st.")
        case .appleUnavailable: ("Apple Intelligence isn't ready", "Turn on Apple Intelligence in Settings and wait until it finishes downloading, or switch back to the standard engine in Tegami settings.")
        case .languageNotSupported: ("Language not supported", "Apple Intelligence can't write in this language yet. Choose another language or switch back to the standard engine in Tegami settings.")
        case .refused, .server, .freeUsedUp, .proOnly: ("Couldn't explain this letter", "Try again with the whole page in the photo, flat and in good light. Your free explanation was not used.")
        }
        return ContentUnavailableView {
            Label(title, systemImage: "exclamationmark.bubble")
        } description: {
            Text(message)
        } actions: {
            if ![.notConfigured, .fairUse, .appleUnavailable, .languageNotSupported].contains(error) {
                Button("Try again") { Task { await send() } }.buttonStyle(.borderedProminent)
            }
        }
    }

    private func send() async {
        let language = ExplainLanguage.find(languageCode) ?? ExplainLanguage.current
        let appleEngine = AppleEngine.selected
        if appleEngine == nil && !store.isPro && ExplainClient.shared.freeRemaining <= 0 {
            stage = .paywall
            return
        }
        stage = .working
        started = Date()
        let engine = appleEngine?.rawValue ?? "claude"
        Analytics.shared.log("scan_submitted", ["pages": pages.count, "language": language.code, "source": request.source.rawValue, "engine": engine])
        do {
            let explanation: Explanation
            if let appleEngine {
                explanation = try await explainWithApple(appleEngine, language: language)
            } else {
                explanation = try await ExplainClient.shared.explain(pages: pages, language: language, transaction: store.transactionJWS)
            }
            let letter = Letter(explanation: explanation, languageCode: language.code, thumbnail: pages.first.flatMap(ExplainClient.thumbnail))
            context.insert(letter)
            try? context.save()
            ReviewPrompt.letterExplained()
            Analytics.shared.log("scan_completed", [
                "seconds": Int(Date().timeIntervalSince(started)),
                "pages": pages.count,
                "language": language.code,
                "urgency": explanation.urgency.rawValue,
                "category": explanation.category,
                "confidence": explanation.confidence.rawValue,
                "readable": explanation.readable,
                "has_deadline": explanation.deadlineDate != nil,
                "has_amount": !explanation.amounts.isEmpty,
                "is_pro": store.isPro,
                "engine": appleEngine == nil ? "claude_\(ExplainClient.shared.lastModel ?? "unknown")" : engine,
            ])
            done(letter)
        } catch let error as ExplainError {
            Analytics.shared.log("scan_failed", ["reason": "\(error)", "seconds": Int(Date().timeIntervalSince(started)), "engine": engine])
            if error == .freeUsedUp {
                ExplainClient.shared.freeRemaining = 0
                stage = .paywall
            } else {
                stage = .failed(error)
            }
        } catch {
            stage = .failed(.server)
        }
    }

    /// Experiment: Apple's models instead of Claude (Settings → Experimental). Free, no server of ours involved.
    private func explainWithApple(_ engine: AppleEngine, language: ExplainLanguage) async throws -> Explanation {
        guard #available(iOS 27.0, *) else { throw ExplainError.appleUnavailable }
        // Re-encode so every page is upright (photos from the library can carry an EXIF rotation).
        let images = pages.prefix(4).compactMap { ExplainClient.jpeg($0).flatMap(UIImage.init(data:))?.cgImage }
        var tokyo = Calendar(identifier: .gregorian)
        tokyo.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let today = Date().formatted(Date.ISO8601FormatStyle(timeZone: tokyo.timeZone).year().month().day())
        do {
            return try await AppleExplainer.explain(images: images, engine: engine,
                                                    languageName: "\(language.englishName) (\(language.nativeName))",
                                                    languageCode: language.code, today: today).explanation
        } catch let error as AppleExplainerError {
            switch error {
            case .unavailable: throw ExplainError.appleUnavailable
            case .languageNotSupported: throw ExplainError.languageNotSupported
            case .refused: throw ExplainError.refused
            case .quotaReached: throw ExplainError.fairUse
            case .offline: throw ExplainError.offline
            case .tooLong, .failed: throw ExplainError.server
            }
        }
    }
}

private struct WorkingView: View {
    let language: String
    @State private var step = 0
    private let timer = Timer.publish(every: 3.5, on: .main, in: .common).autoconnect()

    private var messages: [LocalizedStringKey] {
        ["Reading the Japanese…", "Looking for deadlines and amounts…", "Working out what you need to do…", "Writing it in \(language)…"]
    }

    var body: some View {
        VStack(spacing: 24) {
            SealMark(size: 72)
            ProgressView()
            Text(messages[min(step, messages.count - 1)]).font(.headline).contentTransition(.opacity)
            Text("Usually 15–40 seconds").font(.footnote).foregroundStyle(.secondary)
        }
        .padding()
        .onReceive(timer) { _ in withAnimation { step += 1 } }
        .navigationBarBackButtonHidden()
    }
}

struct DocumentCamera: UIViewControllerRepresentable {
    var finished: ([UIImage]) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(finished: finished) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        let finished: ([UIImage]) -> Void
        init(finished: @escaping ([UIImage]) -> Void) { self.finished = finished }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            finished((0..<scan.pageCount).map { scan.imageOfPage(at: $0) })
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) { finished([]) }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: Error) { finished([]) }
    }
}
