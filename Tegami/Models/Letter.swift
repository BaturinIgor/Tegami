import Foundation
import SwiftData

/// One explained letter, stored only on this device. Deletes are soft (Recently deleted, 30 days).
/// Every property is optional or defaulted so the schema can later sync with CloudKit.
@Model
final class Letter {
    var id: UUID = UUID()
    var createdAt: Date = Date()
    var explanationData: Data = Data()
    var languageCode: String = "en"
    var deadline: Date?
    var doneAt: Date?
    var deletedAt: Date?
    var doneSteps: [Int] = []
    var reminderSet: Bool = false
    var isSample: Bool = false
    @Attribute(.externalStorage) var thumbnail: Data?
    /// Follow-up questions and answers, JSON of [LetterQuestion]. Added in 1.1: optional, so old stores migrate.
    var questionsData: Data?
    /// "up" or "down_<reason>" from "Was this clear?". Added in 1.2: optional, so old stores migrate.
    var feedback: String?

    var questions: [LetterQuestion] {
        get { questionsData.flatMap { try? JSONDecoder().decode([LetterQuestion].self, from: $0) } ?? [] }
        set { questionsData = try? JSONEncoder().encode(newValue) }
    }

    init(explanation: Explanation, languageCode: String, thumbnail: Data?, isSample: Bool = false) {
        self.explanationData = (try? Explanation.encoder.encode(explanation)) ?? Data()
        self.languageCode = languageCode
        self.deadline = explanation.deadlineDate
        self.thumbnail = thumbnail
        self.isSample = isSample
    }

    /// Search in the letters list: title, sender (both scripts), Japanese title and summary, case- and width-insensitive.
    nonisolated static func matches(_ exp: Explanation, query: String) -> Bool {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return true }
        let fields = [exp.docType, exp.sender.name, exp.sender.nameJa, exp.titleJa, exp.summary]
        return fields.contains { $0.range(of: q, options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive]) != nil }
    }

    var explanation: Explanation? { try? Explanation.decoder.decode(Explanation.self, from: explanationData) }

    var isOpen: Bool { doneAt == nil && deletedAt == nil }
}

extension Letter {
    /// Whole days from today (Tokyo calendar) to the deadline; negative when it has passed.
    static func daysLeft(until deadline: Date, now: Date = Screenshots.today) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let from = calendar.startOfDay(for: now)
        let to = calendar.startOfDay(for: deadline)
        return calendar.dateComponents([.day], from: from, to: to).day ?? 0
    }
}

/// One follow-up question about a letter and its answer.
struct LetterQuestion: Codable, Hashable {
    var question: String
    var answer: String
    /// "claude" or an AppleEngine raw value: shown as a small "answered by" note.
    var engine: String
    var askedAt: Date = .now
}

/// A built-in example so people see the value before they have a letter at hand (and for review and screenshots).
enum SampleLetter {
    /// The example in the person's explanation language: Resources/Samples/sample_<code>.json, English if missing.
    static func explanation(in code: String) -> Explanation {
        guard code != "en", let url = url(code), let data = try? Data(contentsOf: url),
              let e = try? Explanation.decoder.decode(Explanation.self, from: data) else { return explanation }
        return e
    }

    static func hasTranslation(_ code: String) -> Bool { code == "en" || url(code) != nil }

    private static func url(_ code: String) -> URL? { Bundle.main.url(forResource: "sample_\(code)", withExtension: "json") }

    static let explanation = Explanation(
        readable: true,
        isOfficial: true,
        sender: .init(name: "Shinjuku City Office, Tax Division", nameJa: "新宿区役所 税務課"),
        docType: "Resident tax bill for 2026, 1st installment",
        titleJa: "令和8年度 特別区民税・都民税 納税通知書",
        category: "resident_tax",
        urgency: .pay,
        summary: "This is your resident tax bill for this year. Pay the 1st installment of ¥18,400 by June 30 at a convenience store, a bank or with a payment app. If paying is hard, you can ask the tax office about paying in smaller parts.",
        deadline: .init(date: "2026-06-30", what: "Pay the 1st installment"),
        amounts: [
            .init(label: "1st installment", yen: 18_400, due: "2026-06-30"),
            .init(label: "2nd installment", yen: 18_300, due: "2026-08-31"),
            .init(label: "3rd installment", yen: 18_300, due: "2026-10-31"),
            .init(label: "4th installment", yen: 18_300, due: "2027-01-31"),
        ],
        steps: [
            .init(title: "Find the payment slip for the 1st installment", detail: "Tear off the slip marked 第1期 at the bottom of the letter. Each installment has its own slip."),
            .init(title: "Pay before June 30", detail: "Take the slip to any convenience store (7-Eleven, Lawson, FamilyMart) or bank and pay in cash. You can also scan the barcode with PayPay or LINE Pay."),
            .init(title: "Keep the receipt", detail: "Keep the stamped receipt. You may need it for a visa renewal."),
            .init(title: "Repeat for the next installments", detail: "Pay each remaining slip by its own date, or pay everything at once with the full-year slip."),
        ],
        bringItems: ["Payment slip (納付書)", "Cash or a payment app"],
        contact: .init(office: "Shinjuku City Office, Tax Division", officeJa: "新宿区役所 税務課", phone: "03-5273-4139", addressJa: "東京都新宿区歌舞伎町1-4-1", hours: "Weekdays 8:30–17:00"),
        ifIgnored: "After the date you get a reminder with a late fee (延滞金), and unpaid resident tax can cause problems when you renew your visa.",
        keyTerms: [
            .init(ja: "住民税", reading: "じゅうみんぜい (juuminzei)", meaning: "Resident tax, paid to your city and prefecture"),
            .init(ja: "納税通知書", reading: "のうぜいつうちしょ (nouzei tsuuchisho)", meaning: "Tax payment notice"),
            .init(ja: "納期限", reading: "のうきげん (noukigen)", meaning: "Payment deadline"),
            .init(ja: "第1期", reading: "だいいっき (dai ikki)", meaning: "1st installment"),
            .init(ja: "延滞金", reading: "えんたいきん (entaikin)", meaning: "Late payment fee"),
        ],
        counterPhrase: .init(ja: "この住民税の納税通知書について、分割で払えるか相談したいです。", reading: "この じゅうみんぜいの のうぜいつうちしょに ついて、ぶんかつで はらえるか そうだん したいです。 (Kono juuminzei no nouzei tsuuchisho ni tsuite, bunkatsu de haraeru ka soudan shitai desu.)", meaning: "I'd like to ask whether I can pay this resident tax bill in installments."),
        fullTranslation: "2026 Special Ward Resident Tax and Metropolitan Resident Tax Payment Notice\n\nYour resident tax for 2026 has been determined as shown below, based on your income in 2025. Please pay each installment by its due date using the attached payment slips.\n\nAnnual amount: ¥73,300\n1st installment: ¥18,400, due June 30, 2026\n2nd installment: ¥18,300, due August 31, 2026\n3rd installment: ¥18,300, due October 31, 2026\n4th installment: ¥18,300, due January 31, 2027\n\nIf you do not pay by the due date, a late fee will be charged. If you have difficulty paying, please contact the Tax Division.",
        uncertain: [],
        confidence: .high
    )
}
