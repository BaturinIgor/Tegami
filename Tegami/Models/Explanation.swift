import Foundation

/// What the server returns for one letter. Keys mirror backend/functions/src/schema.ts: change both together.
struct Explanation: Codable, Hashable {
    struct Sender: Codable, Hashable { var name: String; var nameJa: String }
    struct Deadline: Codable, Hashable { var date: String?; var what: String? }
    struct Amount: Codable, Hashable { var label: String; var yen: Int; var due: String? }
    struct Step: Codable, Hashable { var title: String; var detail: String }
    struct Contact: Codable, Hashable {
        var office: String?; var officeJa: String?; var phone: String?; var addressJa: String?; var hours: String?
    }
    struct Term: Codable, Hashable { var ja: String; var reading: String; var meaning: String }
    struct FormField: Codable, Hashable { var boxJa: String; var meaning: String; var whatToWrite: String; var example: String? }

    enum Urgency: String, Codable { case pay, act, reply, keep, info, suspicious }
    enum Confidence: String, Codable { case high, medium, low }

    var readable: Bool
    var isOfficial: Bool
    var sender: Sender
    var docType: String
    var titleJa: String
    var category: String
    var urgency: Urgency
    var summary: String
    var deadline: Deadline
    var amounts: [Amount]
    var steps: [Step]
    var bringItems: [String]
    var contact: Contact
    var ifIgnored: String?
    var keyTerms: [Term]
    var counterPhrase: Term
    var fullTranslation: String
    var uncertain: [String]
    var confidence: Confidence
    /// Added in 1.2: how to fill in a form that came with the letter. Optional so letters saved earlier still decode.
    var formFields: [FormField]? = nil

    static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.keyDecodingStrategy = .convertFromSnakeCase
        return d
    }()

    static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.keyEncodingStrategy = .convertToSnakeCase
        return e
    }()

    /// Deadline as a date at 9:00 Tokyo time, or nil.
    var deadlineDate: Date? { Self.parseDay(deadline.date) }

    var totalYen: Int { amounts.reduce(0) { $0 + $1.yen } }

    /// The amount to show big at the top, next to the deadline: the one due on the deadline, else the next one still due,
    /// else the first.
    func headlineAmount(now: Date = .now) -> Amount? {
        if let date = deadline.date, let match = amounts.first(where: { $0.due == date }) { return match }
        let today = Calendar(identifier: .gregorian).startOfDay(for: now)
        let upcoming = amounts.compactMap { a in Self.parseDay(a.due).map { (a, $0) } }.filter { $0.1 >= today }.min { $0.1 < $1.1 }
        return upcoming?.0 ?? amounts.first
    }

    static func parseDay(_ text: String?) -> Date? {
        guard let text, text.count == 10 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 9))
    }

    static func formatYen(_ yen: Int) -> String {
        // "¥18,400" as printed on the letter, so it is easy to match with the paper (and with the model's text).
        // Not a currency style: that prints "JPY" or "JP¥" in many locales.
        "¥" + yen.formatted(.number.grouping(.automatic).locale(Locale(identifier: "ja_JP")))
    }
}
