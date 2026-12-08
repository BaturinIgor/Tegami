import SwiftData
import SwiftUI

/// "Ask about this letter": follow-up questions under the explanation.
/// Pro: Claude on our server. Free: Apple Intelligence on supported iPhones. Otherwise the paywall.
struct AskCard: View {
    @Bindable var letter: Letter
    let explanation: Explanation
    @Environment(\.modelContext) private var context
    @State private var draft = ""
    @State private var asking = false
    @State private var failure: LocalizedStringKey?
    @State private var showPaywall = false
    @FocusState private var focused: Bool
    private let store = ProStore.shared

    private static let suggestions: [String.LocalizationValue] = [
        "Can I pay in installments?",
        "What happens if I pay late?",
        "Where can I pay this?",
        "Does this affect my visa?",
    ]

    var body: some View {
        Card(title: "Ask about this letter") {
            ForEach(Array(letter.questions.enumerated()), id: \.offset) { _, item in
                VStack(alignment: .leading, spacing: 6) {
                    Text(verbatim: item.question).font(.subheadline.bold())
                    Text(verbatim: item.answer).font(.callout).textSelection(.enabled)
                    if item.engine != "claude" {
                        Label("Answered by Apple Intelligence", systemImage: "apple.intelligence")
                            .font(.caption2).foregroundStyle(.secondary)
                    }
                }
                .padding(.vertical, 4)
                Divider()
            }

            if letter.questions.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(Array(Self.suggestions.enumerated()), id: \.offset) { _, key in
                            let suggestion = String(localized: key)
                            Button { Task { await ask(suggestion) } } label: {
                                Text(verbatim: suggestion).font(.footnote)
                            }
                            .buttonStyle(.bordered).buttonBorderShape(.capsule)
                            .disabled(asking)
                        }
                    }
                }
            }

            HStack(alignment: .bottom) {
                TextField("Your question", text: $draft, axis: .vertical)
                    .lineLimit(1...4)
                    .focused($focused)
                    .submitLabel(.send)
                    .onSubmit { Task { await ask(draft) } }
                if asking {
                    ProgressView()
                } else {
                    Button {
                        Task { await ask(draft) }
                    } label: {
                        Image(systemName: "arrow.up.circle.fill").font(.title2)
                    }
                    .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .accessibilityLabel(Text("Send"))
                }
            }
            .padding(10)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12))

            if let failure { Text(failure).font(.footnote).foregroundStyle(.red) }
        }
        .sheet(isPresented: $showPaywall) { PaywallView(source: "ask") }
    }

    private enum Route { case claude, apple(AppleEngine) }

    /// Pro uses Claude unless the person chose an Apple engine; free uses Apple if this iPhone can run it.
    private var route: Route? {
        if let chosen = AppleEngine.selected { return .apple(chosen) }
        if store.isPro { return .claude }
        if #available(iOS 27.0, *), AppleExplainer.availability(.auto) == nil { return .apple(.auto) }
        return nil
    }

    private func ask(_ text: String) async {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !asking, question.count <= 500 else { return }
        guard let route else {
            Analytics.shared.log("result_action", ["action": "ask_paywall"])
            showPaywall = true
            return
        }
        let language = ExplainLanguage.find(letter.languageCode) ?? ExplainLanguage.current
        asking = true
        failure = nil
        focused = false
        defer { asking = false }
        let started = Date()
        do {
            let answer: String
            let engine: String
            switch route {
            case .claude:
                answer = try await ExplainClient.shared.ask(question, about: explanation, history: letter.questions,
                                                            language: language, transaction: store.transactionJWS)
                engine = "claude"
            case .apple(let chosen):
                guard #available(iOS 27.0, *) else { throw ExplainError.appleUnavailable }
                let result = try await AppleExplainer.answer(
                    question, about: explanation, history: letter.questions.map { ($0.question, $0.answer) },
                    languageName: "\(language.englishName) (\(language.nativeName))", languageCode: language.code)
                answer = result.text
                engine = chosen == .auto ? result.engine.rawValue : chosen.rawValue
            }
            letter.questions.append(LetterQuestion(question: question, answer: answer, engine: engine))
            try? context.save()
            draft = ""
            // Never the question or answer itself: only that one was asked, how, and how long it took.
            Analytics.shared.log("result_action", ["action": "ask", "engine": engine, "seconds": Int(Date().timeIntervalSince(started))])
        } catch let error as ExplainError {
            Analytics.shared.log("ask_failed", ["reason": "\(error)"])
            switch error {
            case .proOnly: showPaywall = true
            case .offline: failure = "No connection. Try again."
            case .fairUse: failure = "You've reached this month's limit for questions."
            case .languageNotSupported: failure = "Apple Intelligence can't answer in this language yet."
            default: failure = "Couldn't answer right now. Try again."
            }
        } catch let error as AppleExplainerError {
            Analytics.shared.log("ask_failed", ["reason": String("apple_\(error)".prefix(90))])
            switch error {
            case .languageNotSupported: failure = "Apple Intelligence can't answer in this language yet."
            case .offline: failure = "No connection. Try again."
            case .unavailable: failure = "Apple Intelligence isn't ready. Try again later."
            default: failure = "Couldn't answer right now. Try again."
            }
        } catch {
            failure = "Couldn't answer right now. Try again."
        }
    }
}
