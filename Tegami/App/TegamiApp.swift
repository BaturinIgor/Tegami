import PhotosUI
import SwiftData
import SwiftUI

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
        let letter = Letter(explanation: SampleLetter.explanation, languageCode: "en", thumbnail: nil, isSample: true)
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
    @Query(filter: #Predicate<Letter> { $0.deletedAt == nil }, sort: \Letter.createdAt, order: .reverse)
    private var letters: [Letter]
    @State private var scan: ScanRequest?
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var showSettings = false
    @State private var showPaywall = false
    private let store = ProStore.shared

    private var upcoming: [Letter] {
        letters.filter { $0.isOpen && $0.deadline != nil && !$0.isSample }
            .sorted { ($0.deadline ?? .distantFuture) < ($1.deadline ?? .distantFuture) }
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
                if !upcoming.isEmpty {
                    Section("Coming up") {
                        ForEach(upcoming) { letter in
                            NavigationLink(value: letter) { LetterRow(letter: letter, showCountdown: true) }
                        }
                    }
                }
                if !letters.isEmpty {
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
        .onAppear {
            guard path.isEmpty, let scene = Screenshots.scene else { return }
            switch scene {
            case "result", "steps", "counter": if let first = upcoming.first { path = [first] }
            case "scam": if let scam = letters.first(where: { $0.explanation?.urgency == .suspicious }) { path = [scam] }
            case "vi": if let vi = letters.first(where: { $0.languageCode == "vi" }) { path = [vi] }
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
        }
        .padding(.vertical, 8)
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
        var pension = SampleLetter.explanation
        pension.docType = "National Pension: payment notice"
        pension.sender = .init(name: "Japan Pension Service", nameJa: "日本年金機構")
        pension.urgency = .pay
        pension.deadline = .init(date: Self.day(in: 12), what: "Pay or apply for an exemption")
        var health = SampleLetter.explanation
        health.docType = "Health insurance card renewal"
        health.sender = .init(name: "Nerima City Office", nameJa: "練馬区役所")
        health.urgency = .keep
        health.deadline = .init(date: nil, what: nil)
        let resident = Self.dated(SampleLetter.explanation)
        for exp in [health, pension, resident] {
            context.insert(Letter(explanation: exp, languageCode: "en", thumbnail: nil))
        }
        // Opened only by their own scenes; kept out of the home screenshot.
        if Screenshots.scene == "scam" { context.insert(Letter(explanation: scam, languageCode: "en", thumbnail: nil)) }
        if Screenshots.scene == "vi" {
            let vi = Self.dated(Self.vietnamese)
            context.insert(Letter(explanation: vi, languageCode: "vi", thumbnail: nil))
        }
        try? context.save()
    }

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

    /// The resident tax sample explained in Vietnamese, for the "in your language" screenshot.
    static let vietnamese: Explanation = {
        var e = SampleLetter.explanation
        e.sender.name = "Phòng Thuế, Văn phòng quận Shinjuku"
        e.docType = "Hóa đơn thuế cư trú năm 2026, kỳ 1"
        e.summary = "Đây là hóa đơn thuế cư trú năm nay của bạn. Hãy nộp kỳ 1 là ¥18.400 trước hạn tại cửa hàng tiện lợi, ngân hàng hoặc bằng ứng dụng thanh toán. Nếu khó nộp, bạn có thể hỏi phòng thuế về việc chia nhỏ khoản nộp."
        e.deadline.what = "Nộp kỳ 1"
        let labels = ["Kỳ 1", "Kỳ 2", "Kỳ 3", "Kỳ 4"]
        for i in e.amounts.indices { e.amounts[i].label = labels[i] }
        e.steps = [
            .init(title: "Tìm phiếu nộp tiền kỳ 1", detail: "Xé phiếu có ghi 第1期 ở cuối thư. Mỗi kỳ có một phiếu riêng."),
            .init(title: "Nộp trước hạn", detail: "Mang phiếu đến cửa hàng tiện lợi (7-Eleven, Lawson, FamilyMart) hoặc ngân hàng và trả tiền mặt. Bạn cũng có thể quét mã vạch bằng PayPay hoặc LINE Pay."),
            .init(title: "Giữ biên lai", detail: "Giữ biên lai có đóng dấu. Bạn có thể cần nó khi gia hạn visa."),
            .init(title: "Làm tương tự cho các kỳ sau", detail: "Nộp từng phiếu còn lại trước hạn của nó, hoặc nộp một lần cho cả năm."),
        ]
        e.bringItems = ["Phiếu nộp tiền (納付書)", "Tiền mặt hoặc ứng dụng thanh toán"]
        e.contact.office = "Phòng Thuế, Văn phòng quận Shinjuku"
        e.contact.hours = "Ngày thường 8:30–17:00"
        e.ifIgnored = "Sau hạn nộp, bạn sẽ nhận thư nhắc kèm tiền phạt chậm nộp (延滞金). Thuế cư trú chưa nộp có thể gây khó khăn khi gia hạn visa."
        let meanings = ["Thuế cư trú, nộp cho thành phố và tỉnh", "Thông báo nộp thuế", "Hạn nộp", "Kỳ 1", "Tiền phạt chậm nộp"]
        for i in e.keyTerms.indices { e.keyTerms[i].meaning = meanings[i] }
        e.counterPhrase.meaning = "Tôi muốn hỏi xem có thể nộp hóa đơn thuế cư trú này theo nhiều kỳ không."
        e.fullTranslation = "Thông báo nộp thuế cư trú đặc khu và thuế cư trú Tokyo năm 2026\n\nSố thuế cả năm: ¥73.300\nKỳ 1: ¥18.400\nKỳ 2: ¥18.300\nKỳ 3: ¥18.300\nKỳ 4: ¥18.300\n\nNếu không nộp đúng hạn, bạn sẽ phải trả tiền phạt chậm nộp. Nếu khó nộp, hãy liên hệ Phòng Thuế."
        return e
    }()

    /// The resident tax sample with its first installment due in 3 days, so the countdown and the text agree.
    static func dated(_ sample: Explanation) -> Explanation {
        var e = sample
        let offsets = [3, 65, 126, 188]
        for i in e.amounts.indices { e.amounts[i].due = day(in: offsets[min(i, offsets.count - 1)]) }
        e.deadline.date = day(in: 3)
        let due = Calendar.current.date(byAdding: .day, value: 3, to: .now) ?? .now
        let printed = due.formatted(.dateTime.month(.wide).day().locale(Locale(identifier: "en_US")))
        e.summary = e.summary.replacingOccurrences(of: "June 30", with: printed)
        for i in e.steps.indices { e.steps[i].title = e.steps[i].title.replacingOccurrences(of: "June 30", with: printed) }
        return e
    }

    static func day(in days: Int) -> String {
        let date = Calendar.current.date(byAdding: .day, value: days, to: .now) ?? .now
        let p = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", p.year ?? 0, p.month ?? 0, p.day ?? 0)
    }
}
