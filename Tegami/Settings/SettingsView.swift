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
                            LabeledContent(store.activeIsTrial ? LocalizedStringKey("Free trial until") : LocalizedStringKey("Renews"), value: end.formatted(date: .abbreviated, time: .omitted))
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
                    Button("Send feedback") { if let url = Support.mailURL() { openURL(url) } }
                    if !Support.appStoreID.isEmpty, let url = URL(string: "https://apps.apple.com/app/id\(Support.appStoreID)?action=write-review") {
                        Button("Rate Tegami") { openURL(url) }
                    }
                    ShareLink(item: Support.appStoreURL, message: Text("Tegami explains letters from Japanese offices in your language.")) {
                        Text("Tell a friend")
                    }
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
        }
        .analyticsScreen("settings")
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
