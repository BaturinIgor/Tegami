import StoreKit
import SwiftData
import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(ExplainLanguage.storageKey) private var languageCode = ExplainLanguage.current.code
    @State private var analyticsOn = Analytics.shared.isUserEnabled
    @AppStorage(AppleEngine.storageKey) private var appleEngine = ""
    @State private var showPaywall = false
    @State private var showManage = false
    @State private var feedback: Support.Kind?
    @Query(filter: #Predicate<Letter> { $0.deletedAt != nil })
    private var deleted: [Letter]
    private let store = ProStore.shared

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Explain letters in", selection: $languageCode) {
                        ForEach(ExplainLanguage.all) { lang in
                            Text(verbatim: "\(lang.nativeName) · \(lang.englishName)").tag(lang.code)
                        }
                    }
                } footer: {
                    Text("You can also change it before each scan.")
                }

                Section("Tegami Pro") {
                    if store.isPro {
                        if let end = store.activeExpiration {
                            LabeledContent("Renews", value: end.formatted(date: .abbreviated, time: .omitted))
                        }
                        Button("Manage subscription") { showManage = true }
                    } else {
                        Button("Get Tegami Pro") { showPaywall = true }
                        LabeledContent("Free explanations left", value: "\(ExplainClient.shared.freeRemaining)")
                    }
                    Button("Restore purchases") { Task { await store.restore() } }
                }

                if !deleted.isEmpty {
                    Section {
                        NavigationLink("Recently deleted (\(deleted.count))") { RecentlyDeletedView() }
                    } footer: {
                        Text("Deleted letters are kept for 30 days.")
                    }
                }

                Section {
                    Picker("Explanation engine", selection: $appleEngine) {
                        Text("Standard").tag("")
                        ForEach(AppleEngine.allCases) { engine in
                            Text(verbatim: engine.title).tag(engine.rawValue)
                        }
                    }
                } header: {
                    Text("Experimental")
                } footer: {
                    Text("Apple Intelligence engines run on Apple's models: free, but they need iOS 27 with Apple Intelligence turned on and support fewer languages.")
                }

                Section {
                    Toggle("Share anonymous usage data", isOn: $analyticsOn)
                        .onChange(of: analyticsOn) { _, on in Analytics.shared.setEnabled(on) }
                } footer: {
                    Text("Only which screens and buttons are used. Never your letters, names, amounts or dates.")
                }

                Section {
                    Button { feedback = .idea } label: { Label("Share an idea", systemImage: "lightbulb") }
                    Button { feedback = .problem } label: { Label("Something's not working", systemImage: "ladybug") }
                    if let url = Support.writeReviewURL {
                        Button { openURL(url) } label: { Label("Rate Tegami", systemImage: "star") }
                    }
                    ShareLink(item: Support.appStoreURL, message: Text("Tegami explains letters from Japanese offices in your language.")) {
                        Label("Tell a friend", systemImage: "square.and.arrow.up")
                    }
                } header: {
                    Text("Talk to us")
                } footer: {
                    Text("A real person reads every message.")
                }

                Section {
                    Button("Privacy policy") { openURL(Support.privacyURL) }
                    Button("Terms of use") { openURL(Support.termsURL) }
                } footer: {
                    Text(verbatim: "Tegami \(Support.appVersion)")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .sheet(isPresented: $showPaywall) { PaywallView(source: "settings") }
            .manageSubscriptionsSheet(isPresented: $showManage)
            .sheet(item: $feedback) { FeedbackView(kind: $0).presentationDetents([.medium, .large]) }
        }
        .analyticsScreen("settings")
    }
}

/// Feedback form: write here, send by Mail with technical details attached.
struct FeedbackView: View {
    let kind: Support.Kind
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var text = ""
    @State private var noMail = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 14) {
                Text(prompt).foregroundStyle(.secondary)
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .padding(10)
                    .frame(minHeight: 160)
                    .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                if noMail {
                    Text("No Mail app set up. Copied our address: \(Support.email)")
                        .font(.footnote).foregroundStyle(.secondary)
                        .textSelection(.enabled)
                }
                Text("We'll add your iPhone model, iOS and app version, so we can help faster. Never your letters.")
                    .font(.footnote).foregroundStyle(.secondary)
                Spacer()
            }
            .padding(20)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Send", action: send).disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .analyticsScreen("feedback")
    }

    private var title: LocalizedStringKey {
        switch kind {
        case .idea: "Share an idea"
        case .problem: "Something's not working"
        }
    }

    private var prompt: LocalizedStringKey {
        switch kind {
        case .idea: "What would make Tegami more useful for you?"
        case .problem: "What happened? What did you expect instead?"
        }
    }

    private func send() {
        guard let url = Support.mailURL(kind, message: text) else { return }
        openURL(url) { accepted in
            if accepted {
                Analytics.shared.log("result_action", ["action": "feedback_sent", "kind": kind.rawValue])
                // Common cross-app event (same name in all Dawnwell apps).
                Analytics.shared.log("feedback_sent", ["channel": "mailto", "kind": kind.rawValue])
                dismiss()
            } else {
                UIPasteboard.general.string = Support.email
                noMail = true
            }
        }
    }
}

struct RecentlyDeletedView: View {
    @Environment(\.modelContext) private var context
    @Query(filter: #Predicate<Letter> { $0.deletedAt != nil })
    private var deleted: [Letter]

    var body: some View {
        List {
            ForEach(deleted) { letter in
                LetterRow(letter: letter, showCountdown: false)
                    .swipeActions(edge: .leading) {
                        Button("Restore") {
                            letter.deletedAt = nil
                            try? context.save()
                        }
                        .tint(.green)
                    }
                    .swipeActions(edge: .trailing) {
                        Button("Delete now", role: .destructive) {
                            context.delete(letter)
                            try? context.save()
                        }
                    }
            }
        }
        .navigationTitle("Recently deleted")
    }
}
