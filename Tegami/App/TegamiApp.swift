import PhotosUI
import SwiftData
import SwiftUI
import WidgetKit

@main
struct TegamiApp: App {
    let container: ModelContainer

    init() {
        FirebaseSetup.configure()
        Analytics.shared.start()
        let inMemory = Screenshots.isActive
        container = try! ModelContainer(for: Letter.self, configurations: ModelConfiguration(isStoredInMemoryOnly: inMemory))
        if inMemory { ScreenshotData.fill(container.mainContext) }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .modelContainer(container)
                .tint(Theme.accent)
        }
    }
}

enum Theme {
    static let accent = Color("AccentColor")
    /// Hanko-stamp vermilion: brand only (icon, seal mark), never for normal UI states.
    static let stamp = Color(red: 0.82, green: 0.24, blue: 0.20)

    static func style(_ urgency: Explanation.Urgency) -> (label: LocalizedStringKey, icon: String, color: Color) {
        switch urgency {
        case .pay: ("Payment needed", "yensign.circle.fill", .orange)
        case .act: ("Action needed", "exclamationmark.circle.fill", .blue)
        case .reply: ("Reply needed", "arrowshape.turn.up.left.circle.fill", .blue)
        case .keep: ("Keep this document", "tray.full.fill", .teal)
        case .info: ("Just information", "info.circle.fill", .green)
        case .suspicious: ("Possible scam", "exclamationmark.triangle.fill", .red)
        }
    }
}

struct RootView: View {
    @AppStorage("onboarded") private var onboarded = false
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @State private var path: [Letter] = []

    var body: some View {
        Group {
            if onboarded || Screenshots.isActive {
                HomeView(path: $path)
            } else {
                OnboardingView { showSample in
                    onboarded = true
                    if showSample { path = [Self.insertSample(context)] }
                }
            }
        }
        .task {
            await ProStore.shared.load()
            purgeDeleted()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            let open = (try? context.fetchCount(FetchDescriptor<Letter>(predicate: #Predicate { $0.deletedAt == nil && $0.doneAt == nil }))) ?? 0
            Analytics.shared.appBecameActive(openLetters: open)
        }
    }

    static func insertSample(_ context: ModelContext) -> Letter {
        let code = ExplainLanguage.current.code
        let letter = Letter(explanation: SampleLetter.explanation(in: code), languageCode: SampleLetter.hasTranslation(code) ? code : "en",
                            thumbnail: nil, isSample: true)
        context.insert(letter)
        try? context.save()
        return letter
    }

    /// Recently deleted keeps letters for 30 days.
    private func purgeDeleted() {
        let cutoff = Date.now.addingTimeInterval(-30 * 86_400)
        let old = (try? context.fetch(FetchDescriptor<Letter>(predicate: #Predicate { $0.deletedAt != nil }))) ?? []
        for letter in old where (letter.deletedAt ?? .now) < cutoff { context.delete(letter) }
        try? context.save()
    }
}

// MARK: - Onboarding: one screen, then straight to value (sample or own letter). No sign-up, no paywall.

struct OnboardingView: View {
    var finish: (_ showSample: Bool) -> Void
    @AppStorage(ExplainLanguage.storageKey) private var languageCode = ExplainLanguage.current.code

    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            SealMark(size: 96)
            VStack(spacing: 12) {
                Text("Got a letter in Japanese?")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                Text("Take a photo. Tegami tells you what it is, what to do and by when — in your language.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            VStack(alignment: .leading, spacing: 14) {
                Benefit(icon: "calendar.badge.exclamationmark", text: "Deadlines and amounts, never missed")
                Benefit(icon: "list.number", text: "Step-by-step: where to go, what to bring")
                Benefit(icon: "person.wave.2", text: "A phrase to show at the city office counter")
                Benefit(icon: "exclamationmark.shield", text: "Warns you about scam letters")
            }
            .padding(.top, 8)
            Spacer()
            LanguagePickerRow(code: $languageCode)
            VStack(spacing: 12) {
                Button {
                    Analytics.shared.log("onboarding_completed", ["choice": "sample", "language": languageCode])
                    finish(true)
                } label: {
                    Text("See an example").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                Button("I have a letter now") {
                    Analytics.shared.log("onboarding_completed", ["choice": "scan", "language": languageCode])
                    finish(false)
                }
                .controlSize(.large)
            }
        }
        .padding(24)
        .analyticsScreen("onboarding")
        .onAppear { Analytics.shared.log("onboarding_step", ["step": "welcome"]) }
    }
}

private struct Benefit: View {
    let icon: String
    let text: LocalizedStringKey
    var body: some View {
        Label { Text(text) } icon: { Image(systemName: icon).foregroundStyle(Theme.accent) }
            .font(.body)
    }
}

/// The brand seal: a vermilion hanko circle with 手 (te, as in 手紙 tegami, "letter").
struct SealMark: View {
    var size: CGFloat
    var body: some View {
        ZStack {
            Circle().fill(Theme.stamp)
            Circle().strokeBorder(.white.opacity(0.9), lineWidth: size * 0.05).padding(size * 0.08)
            Text(verbatim: "手").font(.system(size: size * 0.5, weight: .bold, design: .serif)).foregroundStyle(.white)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct LanguagePickerRow: View {
    @Binding var code: String
    var body: some View {
        Menu {
            Picker("Explain in", selection: $code) {
                ForEach(ExplainLanguage.all) { lang in
                    Text(verbatim: "\(lang.nativeName) · \(lang.englishName)").tag(lang.code)
                }
            }
        } label: {
            HStack {
                Image(systemName: "globe")
                Text("Explain in")
                Text(verbatim: ExplainLanguage.find(code)?.nativeName ?? code).bold()
                Image(systemName: "chevron.up.chevron.down").font(.caption)
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .background(.thinMaterial, in: Capsule())
        }
        .onChange(of: code) { _, new in
            Analytics.shared.log("language_changed", ["code": new])
            Analytics.shared.setExplainLanguage(new)
        }
    }
}

// MARK: - Home

struct HomeView: View {
    @Binding var path: [Letter]
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Query(filter: #Predicate<Letter> { $0.deletedAt == nil }, sort: \Letter.createdAt, order: .reverse)
    private var letters: [Letter]
    @State private var scan: ScanRequest?
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var showSettings = false
    @State private var showPaywall = false
    @State private var showFileImporter = false
    @State private var query = ""
    @State private var filter = LetterFilter.all
    private let store = ProStore.shared

    enum LetterFilter: String, CaseIterable, Identifiable {
        case all, pay, todo, done
        var id: String { rawValue }
        var title: LocalizedStringKey {
            switch self {
            case .all: "All"
            case .pay: "To pay"
            case .todo: "To do"
            case .done: "Done"
            }
        }
        func keeps(_ letter: Letter, _ exp: Explanation) -> Bool {
            switch self {
            case .all: true
            case .pay: letter.isOpen && exp.urgency == .pay
            case .todo: letter.isOpen && [.pay, .act, .reply].contains(exp.urgency)
            case .done: letter.doneAt != nil
            }
        }
    }

    private var isFiltering: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty || filter != .all }

    private var found: [Letter] {
        letters.filter { letter in
            guard let exp = letter.explanation else { return false }
            return filter.keeps(letter, exp) && Letter.matches(exp, query: query)
        }
    }

    private var upcoming: [Letter] {
        letters.filter { $0.isOpen && $0.deadline != nil && !$0.isSample }
            .sorted { ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture) }
    }

    /// What the "Next deadline" widget shows: the nearest deadline that has not passed yet.
    private var nextDeadline: NextDeadline? {
        let today = Calendar.current.startOfDay(for: .now)
        let future = upcoming.filter { ($0.deadline ?? .distantPast) >= today }
        guard let first = future.first, let date = first.deadline, let exp = first.explanation else { return nil }
        return NextDeadline(title: exp.docType, what: exp.deadline.what, date: date,
                            isPayment: exp.urgency == .pay, moreCount: future.count - 1)
    }

    /// A letter shared from another app (share extension) waits in the App Group until the app comes to the front.
    private func takeShared() {
        guard scan == nil, !Screenshots.isActive, let waiting = SharedInbox.oldest() else { return }
        let pages = FileImport.pages(from: waiting.files)
        try? FileManager.default.removeItem(at: waiting.batch)
        if !pages.isEmpty { scan = ScanRequest(source: .share, pages: pages) }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                Section {
                    scanCard
                } footer: {
                    if !store.isPro {
                        freeFooter
                    }
                }
                if letters.count >= 4 {
                    Picker("Show", selection: $filter) {
                        ForEach(LetterFilter.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                }
                if isFiltering {
                    Section {
                        ForEach(found) { letter in
                            NavigationLink(value: letter) { LetterRow(letter: letter, showCountdown: letter.isOpen) }
                        }
                        if found.isEmpty {
                            Text("No letters found").foregroundStyle(.secondary)
                        }
                    }
                } else if !upcoming.isEmpty {
                    Section("Coming up") {
                        ForEach(upcoming) { letter in
                            NavigationLink(value: letter) { LetterRow(letter: letter, showCountdown: true) }
                        }
                    }
                }
                if isFiltering {
                    EmptyView()
                } else if !letters.isEmpty {
                    let upcomingIDs = Set(upcoming.map(\.id))
                    Section(upcoming.isEmpty ? LocalizedStringKey("Letters") : LocalizedStringKey("Other letters")) {
                        ForEach(letters.filter { !upcomingIDs.contains($0.id) }) { letter in
                            NavigationLink(value: letter) { LetterRow(letter: letter, showCountdown: false) }
                        }
                        .onDelete { offsets in
                            let shown = letters.filter { !Set(upcoming.map(\.id)).contains($0.id) }
                            for i in offsets {
                                shown[i].deletedAt = .now
                                Reminders.cancel(letterID: shown[i].id)
                            }
                            try? context.save()
                        }
                    }
                } else {
                    Section {
                        Button {
                            Analytics.shared.log("sample_opened", ["source": "home_empty"])
                            path.append(RootView.insertSample(context))
                        } label: {
                            Label("See an example letter", systemImage: "doc.text.magnifyingglass")
                        }
                    } footer: {
                        Text("Your letters stay on this iPhone. Photos are sent only to explain them and are not kept on our servers.")
                    }
                }
            }
            .navigationTitle("Tegami")
            .searchable(text: $query, prompt: Text("Search letters"))
            .onSubmit(of: .search) { Analytics.shared.log("result_action", ["action": "search"]) }
            .onChange(of: filter) { _, f in Analytics.shared.log("result_action", ["action": "filter_\(f.rawValue)"]) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: { Image(systemName: "gearshape") }
                        .accessibilityLabel(Text("Settings"))
                }
            }
            .navigationDestination(for: Letter.self) { ResultView(letter: $0) }
            .fullScreenCover(item: $scan) { request in
                ScanFlow(request: request) { letter in
                    scan = nil
                    if let letter { path.append(letter) }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .sheet(isPresented: $showPaywall) { PaywallView(source: "home_footer") }
            .onChange(of: photoItems) { _, items in
                guard !items.isEmpty else { return }
                Task {
                    var images: [UIImage] = []
                    for item in items {
                        if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) { images.append(image) }
                    }
                    photoItems = []
                    if !images.isEmpty { scan = ScanRequest(source: .photos, pages: images) }
                }
            }
        }
        .analyticsScreen("home")
        .onAppear { takeShared() }
        .onChange(of: scenePhase) { _, phase in if phase == .active { takeShared() } }
        // "Open in Tegami" from Files or Mail: iOS hands over a copy.
        .onOpenURL { url in
            guard url.isFileURL, scan == nil, !Screenshots.isActive else { return }
            let pages = FileImport.pages(from: [url])
            try? FileManager.default.removeItem(at: url)
            if !pages.isEmpty { scan = ScanRequest(source: .share, pages: pages) }
        }
        .task(id: nextDeadline) {
            guard !Screenshots.isActive else { return }
            if NextDeadline.save(nextDeadline) { WidgetCenter.shared.reloadAllTimelines() }
        }
        .onAppear {
            guard path.isEmpty, let scene = Screenshots.scene else { return }
            switch scene {
            case "result", "steps", "counter", "ask": if let first = upcoming.first { path = [first] }
            case "scam": if let scam = letters.first(where: { $0.explanation?.urgency == .suspicious }) { path = [scam] }
            case "vi": if let vi = letters.first(where: { $0.languageCode == "vi" }) { path = [vi] }
            case "paywall": showPaywall = true
            default: break
            }
        }
    }

    private var scanCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                SealMark(size: 40)
                VStack(alignment: .leading) {
                    Text("Explain a letter").font(.title3.bold())
                    Text("City office, tax, pension, insurance, immigration…").font(.subheadline).foregroundStyle(.secondary)
                }
            }
            Button {
                Analytics.shared.log("scan_started", ["source": "camera"])
                scan = ScanRequest(source: .camera, pages: [])
            } label: {
                Label("Scan with camera", systemImage: "camera.viewfinder").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            PhotosPicker(selection: $photoItems, maxSelectionCount: 4, matching: .images) {
                Label("Choose photos", systemImage: "photo.on.rectangle").frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
            .simultaneousGesture(TapGesture().onEnded { Analytics.shared.log("scan_started", ["source": "photos"]) })
            Button {
                Analytics.shared.log("scan_started", ["source": "files"])
                showFileImporter = true
            } label: {
                Label("Import a PDF or file", systemImage: "doc.badge.plus").font(.subheadline).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 8)
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: FileImport.types, allowsMultipleSelection: true) { result in
            guard case .success(let urls) = result else { return }
            let pages = FileImport.pages(from: urls)
            if !pages.isEmpty { scan = ScanRequest(source: .files, pages: pages) }
        }
    }

    @ViewBuilder private var freeFooter: some View {
        let left = ExplainClient.shared.freeRemaining
        Button {
            showPaywall = true
        } label: {
            Text(left > 0 ? LocalizedStringKey("\(left) free explanations left · Get unlimited") : LocalizedStringKey("Free explanations used · Get Tegami Pro"))
                .font(.footnote)
        }
    }
}

struct LetterRow: View {
    let letter: Letter
    let showCountdown: Bool

    var body: some View {
        let exp = letter.explanation
        HStack(spacing: 12) {
            if let exp {
                let style = Theme.style(exp.urgency)
                Image(systemName: letter.doneAt == nil ? style.icon : "checkmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(letter.doneAt == nil ? style.color : .secondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: exp?.docType ?? "—").font(.headline).lineLimit(2)
                HStack(spacing: 6) {
                    if letter.isSample { Text("Example").font(.caption.bold()).foregroundStyle(Theme.accent) }
                    Text(verbatim: exp?.sender.name ?? "").font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                }
            }
            Spacer()
            if showCountdown, let deadline = letter.deadline {
                CountdownBadge(deadline: deadline)
            }
        }
        .opacity(letter.doneAt == nil ? 1 : 0.6)
    }
}

struct CountdownBadge: View {
    let deadline: Date
    var body: some View {
        let days = Letter.daysLeft(until: deadline)
        Group {
            if days < 0 { Text("Passed") }
            else if days == 0 { Text("Today") }
            else { Text("\(days) days") }
        }
        .font(.caption.bold())
        .padding(.horizontal, 8).padding(.vertical, 4)
        .background((days <= 3 ? Color.orange : Theme.accent).opacity(0.15), in: Capsule())
        .foregroundStyle(days <= 3 ? Color.orange : Theme.accent)
    }
}

// MARK: - Screenshot data

enum ScreenshotData {
    @MainActor
    static func fill(_ context: ModelContext) {
        // The explanations are in the screenshot's language: what a person with that iPhone language would see.
        let code = ExplainLanguage.current.code
        let names = otherLetters[code] ?? otherLetters["en"]!
        var pension = SampleLetter.explanation(in: code)
        pension.docType = names[0]
        pension.sender = .init(name: names[1], nameJa: "日本年金機構")
        pension.deadline = .init(date: Self.day(in: 12), what: nil)
        var health = SampleLetter.explanation(in: code)
        health.docType = names[2]
        health.sender = .init(name: names[3], nameJa: "練馬区役所")
        health.urgency = .keep
        health.deadline = .init(date: nil, what: nil)
        for exp in [health, pension, SampleLetter.explanation(in: code)] {
            context.insert(Letter(explanation: exp, languageCode: code, thumbnail: nil))
        }
        // Opened only by their own scenes; kept out of the home screenshot.
        if Screenshots.scene == "scam" { context.insert(Letter(explanation: scam, languageCode: "en", thumbnail: nil)) }
        if Screenshots.scene == "vi" {
            context.insert(Letter(explanation: SampleLetter.explanation(in: "vi"), languageCode: "vi", thumbnail: nil))
        }
        try? context.save()
    }

    /// Pension notice title and sender, health insurance title and sender.
    static let otherLetters: [String: [String]] = [
        "en": ["National Pension: payment notice", "Japan Pension Service", "Health insurance card renewal", "Nerima City Office"],
        "vi": ["Lương hưu quốc dân: thông báo đóng tiền", "Cơ quan Hưu trí Nhật Bản", "Gia hạn thẻ bảo hiểm y tế", "Văn phòng quận Nerima"],
        "zh-Hans": ["国民年金：缴费通知", "日本年金机构", "健康保险证更新", "练马区役所"],
        "ko": ["국민연금: 납부 안내", "일본연금기구", "건강보험증 갱신", "네리마 구청"],
        "pt-BR": ["Pensão Nacional: aviso de pagamento", "Serviço de Pensões do Japão", "Renovação do cartão do seguro de saúde", "Prefeitura de Nerima"],
    ]

    static let scam: Explanation = {
        var e = SampleLetter.explanation
        e.isOfficial = false
        e.urgency = .suspicious
        e.category = "other"
        e.sender = .init(name: "\"Civil Lawsuit Management Center\" (not a real office)", nameJa: "民事訴訟管理センター")
        e.docType = "Fake final notice for an unpaid website fee"
        e.titleJa = "【最終通告】未払い料金のお知らせ"
        e.summary = "This letter has the classic signs of a scam: it demands ¥298,000 for a website you never used, threatens to seize your salary within days, and asks you to pay into a personal bank account or with prepaid cards. Real courts and offices never do this. Do not pay and do not call the number."
        e.deadline = .init(date: nil, what: nil)
        e.amounts = []
        e.steps = [
            .init(title: "Don't pay and don't call", detail: "The phone number and bank account belong to the scammers."),
            .init(title: "Ask the police consultation line", detail: "Call #9110 (police consultation) or your city's consumer center at 188 if you are worried."),
            .init(title: "Keep the letter", detail: "It can help the police if others receive the same letter."),
        ]
        e.bringItems = []
        e.contact = .init(office: "Police consultation line", officeJa: "警察相談専用電話", phone: "#9110", addressJa: nil, hours: nil)
        e.ifIgnored = "Nothing. A real lawsuit always comes from a court in a special envelope (特別送達), never as a letter like this."
        return e
    }()

    static func day(in days: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: days, to: Screenshots.today) ?? Screenshots.today
        let p = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }
}
