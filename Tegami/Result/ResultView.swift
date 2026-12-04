import EventKit
import EventKitUI
import SwiftData
import SwiftUI

/// The explanation of one letter. Order follows the questions people ask: is this a problem? what do I do? by when?
struct ResultView: View {
    @Bindable var letter: Letter
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @State private var showCounter = false
    @State private var showCalendar = false
    @State private var showTranslation = false
    @State private var reminderDenied = false

    var body: some View {
        if let exp = letter.explanation {
            content(exp)
        } else {
            ContentUnavailableView("This letter can't be shown", systemImage: "doc.questionmark")
        }
    }

    private func content(_ exp: Explanation) -> some View {
        let style = Theme.style(exp.urgency)
        return ScrollViewReader { proxy in ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                if letter.isSample {
                    Label("This is an example. Scan your own letter from the home screen.", systemImage: "sparkles")
                        .font(.subheadline).padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
                }
                if exp.urgency == .suspicious {
                    Label("This may be a scam. Don't pay or call numbers from this letter. Check with the office using the number on its official website.",
                          systemImage: "exclamationmark.triangle.fill")
                        .font(.subheadline.bold()).foregroundStyle(.white).padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.red, in: RoundedRectangle(cornerRadius: 12))
                }
                if !exp.readable {
                    Label("The photo was hard to read. Retake it flat, in good light, with the whole page visible.", systemImage: "camera.metering.unknown")
                        .font(.subheadline).padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.orange.opacity(0.15), in: RoundedRectangle(cornerRadius: 12))
                }

                VStack(alignment: .leading, spacing: 6) {
                    Label { Text(style.label) } icon: { Image(systemName: style.icon) }
                        .font(.subheadline.bold()).foregroundStyle(style.color)
                    Text(verbatim: exp.docType).font(.title2.bold())
                    Text(verbatim: exp.sender.name).font(.subheadline).foregroundStyle(.secondary)
                    Text(verbatim: exp.titleJa).font(.footnote).foregroundStyle(.tertiary).textSelection(.enabled)
                }

                Card { Text(verbatim: exp.summary).font(.body) }

                if let deadline = exp.deadlineDate { deadlineCard(exp, deadline: deadline) }
                if !exp.amounts.isEmpty { amountsCard(exp) }
                if !exp.steps.isEmpty { stepsCard(exp).id("steps") }
                if let fields = exp.formFields, !fields.isEmpty { formCard(fields) }
                if !exp.bringItems.isEmpty {
                    Card(title: "What to bring") {
                        ForEach(exp.bringItems, id: \.self) { item in
                            Label { Text(verbatim: item) } icon: { Image(systemName: "bag") }
                        }
                    }
                }

                Button {
                    Analytics.shared.log("result_action", ["action": "counter"])
                    showCounter = true
                } label: {
                    Label("Show at the counter", systemImage: "person.wave.2").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent).controlSize(.large)

                contactCard(exp)

                if !letter.isSample { AskCard(letter: letter, explanation: exp).id("ask") }

                if let ignored = exp.ifIgnored {
                    Card(title: "If you do nothing") { Text(verbatim: ignored) }
                }
                if !exp.keyTerms.isEmpty {
                    Card(title: "Words in this letter") {
                        ForEach(exp.keyTerms, id: \.self) { term in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(verbatim: term.ja).font(.headline)
                                Text(verbatim: term.reading).font(.caption).foregroundStyle(.secondary)
                                Text(verbatim: term.meaning).font(.subheadline)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }
                DisclosureGroup("Full translation", isExpanded: $showTranslation) {
                    Text(verbatim: exp.fullTranslation).font(.callout).textSelection(.enabled).padding(.top, 8)
                }
                .onChange(of: showTranslation) { _, open in if open { Analytics.shared.log("result_action", ["action": "translation"]) } }
                .padding().background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))

                if !exp.uncertain.isEmpty || exp.confidence != .high {
                    Card(title: "Please double-check") {
                        ForEach(exp.uncertain, id: \.self) { item in Text(verbatim: "• \(item)") }
                        if exp.confidence == .low { Text("Parts of this letter were hard to read. Check the important details with the office.") }
                    }
                }
                Text("Tegami explains letters to help you understand them. It is not legal or tax advice. For anything important, confirm with the office that sent the letter.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            .padding()
        }
        .onAppear {
            // App Store screenshots (-Screenshots steps|counter).
            if Screenshots.scene == "steps" { proxy.scrollTo("steps", anchor: .top) }
            if Screenshots.scene == "ask" { proxy.scrollTo("ask", anchor: .top) }
            if Screenshots.scene == "counter" { showCounter = true }
        }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(exp.docType)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: Self.shareText(exp)) { Image(systemName: "square.and.arrow.up") }
                    .simultaneousGesture(TapGesture().onEnded { Analytics.shared.log("result_action", ["action": "share"]) })
            }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    letter.doneAt = letter.doneAt == nil ? .now : nil
                    if letter.doneAt != nil { Reminders.cancel(letterID: letter.id) }
                    try? context.save()
                    Analytics.shared.log("result_action", ["action": letter.doneAt == nil ? "undone" : "done"])
                } label: {
                    Image(systemName: letter.doneAt == nil ? "checkmark.circle" : "checkmark.circle.fill")
                }
                .accessibilityLabel(Text(letter.doneAt == nil ? LocalizedStringKey("Mark as done") : LocalizedStringKey("Mark as not done")))
            }
        }
        .fullScreenCover(isPresented: $showCounter) { CounterCard(explanation: exp) }
        .sheet(isPresented: $showCalendar) {
            CalendarEditor(title: exp.deadline.what ?? exp.docType, date: exp.deadlineDate ?? .now, notes: exp.summary)
        }
        .alert("Notifications are off", isPresented: $reminderDenied) {
            Button("Open Settings") { if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) } }
            Button("OK", role: .cancel) {}
        } message: {
            Text("Turn on notifications for Tegami in Settings to get deadline reminders.")
        }
        .analyticsScreen(letter.isSample ? "result_sample" : "result")
        // Dates and yen in the language of the explanation, not the phone's.
        .environment(\.locale, ExplainLanguage.locale(for: letter.languageCode))
    }

    private func deadlineCard(_ exp: Explanation, deadline: Date) -> some View {
        Card(title: "Deadline") {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading) {
                    Text(deadline, format: .dateTime.weekday(.wide).day().month(.wide).year()).font(.title3.bold())
                    if let what = exp.deadline.what { Text(verbatim: what).foregroundStyle(.secondary) }
                }
                Spacer()
                CountdownBadge(deadline: deadline)
            }
            if letter.doneAt == nil && deadline > .now && !letter.isSample {
                HStack {
                    Button {
                        Task {
                            let ok = await Reminders.schedule(letterID: letter.id, title: exp.docType, deadline: deadline)
                            letter.reminderSet = ok
                            try? context.save()
                            reminderDenied = !ok
                            Analytics.shared.log("result_action", ["action": "remind", "granted": ok])
                            if ok { ReviewPrompt.goodMoment() }
                        }
                    } label: {
                        Label(letter.reminderSet ? LocalizedStringKey("Reminder set") : LocalizedStringKey("Remind me"), systemImage: letter.reminderSet ? "bell.fill" : "bell")
                    }
                    .buttonStyle(.bordered)
                    .disabled(letter.reminderSet)
                    Button {
                        Analytics.shared.log("result_action", ["action": "calendar"])
                        showCalendar = true
                    } label: {
                        Label("Calendar", systemImage: "calendar.badge.plus")
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }

    private func amountsCard(_ exp: Explanation) -> some View {
        Card(title: "Amount") {
            ForEach(exp.amounts, id: \.self) { amount in
                HStack {
                    VStack(alignment: .leading) {
                        Text(verbatim: amount.label)
                        if let due = Explanation.parseDay(amount.due) {
                            Text(due, format: .dateTime.day().month().year()).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    Spacer()
                    Text(verbatim: Explanation.formatYen(amount.yen)).font(.headline.monospacedDigit())
                }
            }
        }
    }

    private func stepsCard(_ exp: Explanation) -> some View {
        Card(title: "What to do") {
            ForEach(Array(exp.steps.enumerated()), id: \.offset) { index, step in
                let done = letter.doneSteps.contains(index)
                Button {
                    if done { letter.doneSteps.removeAll { $0 == index } } else { letter.doneSteps.append(index) }
                    try? context.save()
                    Analytics.shared.log("result_action", ["action": "step_checked"])
                } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "\(index + 1).circle")
                            .font(.title3).foregroundStyle(done ? Color.green : Theme.accent)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: step.title).font(.headline).strikethrough(done)
                            Text(verbatim: step.detail).font(.subheadline).foregroundStyle(.secondary)
                        }
                        .multilineTextAlignment(.leading)
                    }
                }
                .buttonStyle(.plain)
                .padding(.vertical, 2)
            }
        }
    }

    /// How to fill in the form that came with the letter, box by box.
    private func formCard(_ fields: [Explanation.FormField]) -> some View {
        Card(title: "How to fill in the form") {
            ForEach(Array(fields.enumerated()), id: \.offset) { _, field in
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: field.boxJa).font(.headline)
                        Text(verbatim: field.meaning).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Text(verbatim: field.whatToWrite).font(.callout)
                    if let example = field.example {
                        Text(verbatim: example)
                            .font(.callout.monospaced()).textSelection(.enabled)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6))
                    }
                }
                .padding(.vertical, 2)
            }
        }
    }

    @ViewBuilder private func contactCard(_ exp: Explanation) -> some View {
        let c = exp.contact
        if c.office != nil || c.phone != nil || c.addressJa != nil {
            Card(title: "Contact") {
                if let office = c.office { Text(verbatim: office).font(.headline) }
                if let officeJa = c.officeJa { Text(verbatim: officeJa).font(.subheadline).foregroundStyle(.secondary).textSelection(.enabled) }
                if let hours = c.hours { Label { Text(verbatim: hours) } icon: { Image(systemName: "clock") } }
                if let phone = c.phone, let url = URL(string: "tel:\(phone.filter { $0.isNumber })") {
                    Button {
                        Analytics.shared.log("result_action", ["action": "call"])
                        openURL(url)
                    } label: { Label { Text(verbatim: phone) } icon: { Image(systemName: "phone") } }
                }
                if let address = c.addressJa,
                   let url = URL(string: "maps://?q=\(address.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                    Button {
                        Analytics.shared.log("result_action", ["action": "map"])
                        openURL(url)
                    } label: { Label { Text(verbatim: address) } icon: { Image(systemName: "map") } }
                }
            }
        }
    }

    /// Shared text ends with a link: every share is a small ad in the communities where foreigners help each other.
    static func shareText(_ exp: Explanation) -> String {
        var lines = [exp.docType, exp.summary]
        if let date = exp.deadlineDate {
            lines.append(String(localized: "Deadline: \(date.formatted(date: .long, time: .omitted))"))
        }
        if !exp.amounts.isEmpty { lines.append(Explanation.formatYen(exp.totalYen)) }
        if !exp.steps.isEmpty {
            lines.append(exp.steps.enumerated().map { "\($0.offset + 1). \($0.element.title)" }.joined(separator: "\n"))
        }
        lines.append(String(localized: "Explained by Tegami, the app that reads Japanese letters for you: \(Support.appStoreURL.absoluteString)"))
        return lines.joined(separator: "\n\n")
    }
}

struct Card<Content: View>: View {
    var title: LocalizedStringKey?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title { Text(title).font(.caption.bold()).textCase(.uppercase).foregroundStyle(.secondary) }
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.background.secondary, in: RoundedRectangle(cornerRadius: 14))
    }
}

/// Full-screen card in large Japanese to show office staff. Staff read it; the person doesn't have to speak.
struct CounterCard: View {
    let explanation: Explanation
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                Spacer()
                Button { dismiss() } label: { Image(systemName: "xmark.circle.fill").font(.title) }
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text("Close"))
            }
            Text(verbatim: "恐れ入ります。日本語があまり分かりません。こちらをお読みください。")
                .font(.title3).foregroundStyle(.secondary)
            Text(verbatim: explanation.counterPhrase.ja)
                .font(.system(size: 34, weight: .bold))
                .minimumScaleFactor(0.5)
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: "書類：\(explanation.titleJa)")
                Text(verbatim: "差出人：\(explanation.contact.officeJa ?? explanation.sender.nameJa)")
            }
            .font(.title3)
            Spacer()
            Divider()
            Text(verbatim: explanation.counterPhrase.reading).font(.callout).foregroundStyle(.secondary)
            Text(verbatim: explanation.counterPhrase.meaning).font(.headline)
        }
        .padding(24)
        .background(Color(.systemBackground))
        .analyticsScreen("counter_card")
    }
}

/// Adds the deadline with the system editor: no calendar permission needed (write-only through the editor).
struct CalendarEditor: UIViewControllerRepresentable {
    let title: String
    let date: Date
    let notes: String
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> EKEventEditViewController {
        let store = EKEventStore()
        let event = EKEvent(eventStore: store)
        event.title = title
        event.isAllDay = true
        event.startDate = date
        event.endDate = date
        event.notes = notes
        event.addAlarm(EKAlarm(relativeOffset: -3 * 86_400 + 9 * 3600))
        let controller = EKEventEditViewController()
        controller.eventStore = store
        controller.event = event
        controller.editViewDelegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: EKEventEditViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    final class Coordinator: NSObject, EKEventEditViewDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }
        func eventEditViewController(_ controller: EKEventEditViewController, didCompleteWith action: EKEventEditViewAction) {
            if action == .saved { Task { @MainActor in Analytics.shared.log("calendar_saved") } }
            dismiss()
        }
    }
}
