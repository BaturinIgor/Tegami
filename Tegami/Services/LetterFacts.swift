import Foundation

/// Dates, yen amounts and phone numbers read straight from the OCR text, without any model.
/// Apple's models are small: they mix up era years and now and then invent a number. These facts go into the prompt
/// as hints and afterwards check the answer: a number that is not on the letter does not reach the person.
struct LetterFacts: Equatable {
    struct Day: Equatable { var printed: String; var iso: String }
    var dates: [Day] = []
    var yen: [Int] = []
    var phones: [String] = []

    /// Too little text means OCR failed (a blurry photo): then the facts prove nothing and nothing is filtered.
    var isReliable = false

    init(text: String) {
        // NFKC: full-width digits, commas, hyphens and ￥ become ASCII.
        let t = text.precomposedStringWithCompatibilityMapping
            .replacingOccurrences(of: "ー", with: "-").replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "‐", with: "-").replacingOccurrences(of: "—", with: "-")
        isReliable = t.filter { !$0.isWhitespace }.count >= 40

        func matches(_ pattern: String) -> [[String]] {
            guard let re = try? NSRegularExpression(pattern: pattern) else { return [] }
            return re.matches(in: t, range: NSRange(t.startIndex..., in: t)).map { m in
                (0..<m.numberOfRanges).map { i in Range(m.range(at: i), in: t).map { String(t[$0]) } ?? "" }
            }
        }
        func add(_ printed: String, _ y: Int, _ m: Int, _ d: Int) {
            guard (2000...2100).contains(y), (1...12).contains(m), (1...31).contains(d) else { return }
            let iso = String(format: "%04d-%02d-%02d", y, m, d)
            if !dates.contains(where: { $0.iso == iso }) { dates.append(Day(printed: printed, iso: iso)) }
        }
        func era(_ name: String, _ year: String) -> Int? {
            let n = year == "元" ? 1 : Int(year)
            guard let n else { return nil }
            switch name {
            case "令和", "R": return 2018 + n
            case "平成", "H": return 1988 + n
            default: return nil
            }
        }
        // 令和8年6月30日, R8年6月30日, 平成31年4月1日, 令和元年…
        for g in matches(#"(令和|平成|R|H)\s*(\d{1,2}|元)\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日"#) {
            if let y = era(g[1], g[2]), let m = Int(g[3]), let d = Int(g[4]) { add(g[0], y, m, d) }
        }
        // 5年8月14日 with the era left out (utility bills, meter slips): the current era, 令和.
        // Not after an era name (令和, 平成, 昭和, 大正, 明治, R/H/S/T/M), so a birth date 昭和63年 does not become 2081.
        for g in matches(#"(?<![\d年]|[和成正治RHSTM]\s{0,3})(\d{1,2})\s*年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日"#) {
            if let y = era("令和", g[1]), let m = Int(g[2]), let d = Int(g[3]) { add(g[0], y, m, d) }
        }
        // R8.6.30, 令和8.6.30
        for g in matches(#"(令和|R)\s*(\d{1,2})[./](\d{1,2})[./](\d{1,2})"#) {
            if let y = era(g[1], g[2]), let m = Int(g[3]), let d = Int(g[4]) { add(g[0], y, m, d) }
        }
        // 2026年6月30日, 2026/6/30, 2026-06-30, 2026.6.30
        for g in matches(#"(20\d\d)\s*(?:年\s*(\d{1,2})\s*月\s*(\d{1,2})\s*日|[./-](\d{1,2})[./-](\d{1,2}))"#) {
            let m = Int(g[2]) ?? Int(g[4]), d = Int(g[3]) ?? Int(g[5])
            if let y = Int(g[1]), let m, let d { add(g[0], y, m, d) }
        }

        // 73,300円, ¥73,300, 金73,300円
        for g in matches(#"(?:¥\s*([\d,]+\d)|([\d,]*\d)\s*円)"#) {
            let digits = (g[1].isEmpty ? g[2] : g[1]).replacingOccurrences(of: ",", with: "")
            if let v = Int(digits), v > 0, !yen.contains(v) { yen.append(v) }
        }

        // 03-1234-5678, 0120-123-456, 090-1234-5678, 03(1234)5678
        for g in matches(#"(?<!\d)(0\d{1,4})[-(\s]\s*(\d{1,4})[-)\s]\s*(\d{3,4})(?!\d)"#) {
            let phone = "\(g[1])-\(g[2])-\(g[3])"
            if phone.filter(\.isNumber).count >= 10, !phones.contains(phone) { phones.append(phone) }
        }

        // Offices never ask for money to a person's account or in gift cards; the small models miss this.
        let compact = t.filter { !$0.isWhitespace }
        scamSignals = Self.scamWords.filter { compact.localizedCaseInsensitiveContains($0) }
        if compact.contains("電子マネー"), phones.contains(where: { $0.hasPrefix("090") || $0.hasPrefix("080") || $0.hasPrefix("070") }) {
            scamSignals.append("電子マネー + mobile number")
        }
    }

    static let scamWords = ["個人名義", "ギフトカード", "ギフト券", "プリペイドカード", "Amazonギフト", "アマゾンギフト",
                            "iTunesカード", "AppleGiftCard", "GooglePlayカード", "グーグルプレイ", "電子マネーカード"]

    /// Words in the letter that only scams use. Any one makes the letter suspicious, whatever the model said.
    var scamSignals: [String] = []
    var looksLikeScam: Bool { !scamSignals.isEmpty }

    /// A few lines for the prompt. Empty when nothing was found.
    var promptHint: String {
        var lines = [String]()
        if !dates.isEmpty { lines.append("Dates printed on the letter, already converted: " + dates.map { "\($0.printed) = \($0.iso)" }.joined(separator: "; ")) }
        if !yen.isEmpty { lines.append("Yen amounts printed on the letter: " + yen.map(String.init).joined(separator: ", ")) }
        if !phones.isEmpty { lines.append("Phone numbers printed on the letter: " + phones.joined(separator: ", ")) }
        guard !lines.isEmpty else { return "" }
        return "Facts the app read from the letter (exact; use only these for dates, amounts and phone numbers):\n" + lines.joined(separator: "\n")
    }

    /// Drops what the letter does not contain and fills the phone number when the model missed it.
    func check(_ e: Explanation) -> Explanation {
        guard isReliable else { return e }
        var e = e
        if looksLikeScam {
            // The scam banner says what to do; the model's "pay by …" steps must not reach the person.
            e.urgency = .suspicious
            e.isOfficial = false
            e.deadline.date = nil
            e.steps = []
            e.bringItems = []
            e.ifIgnored = nil
            e.contact.phone = nil
            for i in e.amounts.indices { e.amounts[i].due = nil }
            if !e.uncertain.contains(where: { $0.contains("scam") }) { e.uncertain.append("scam signs: " + scamSignals.joined(separator: ", ")) }
        }
        let isoDates = Set(dates.map(\.iso))
        if let d = e.deadline.date, !isoDates.contains(d) {
            e.deadline.date = nil
            if e.confidence == .high { e.confidence = .medium }
        }
        e.amounts = e.amounts.filter { yen.contains($0.yen) }
        for i in e.amounts.indices where e.amounts[i].due.map({ !isoDates.contains($0) }) ?? false { e.amounts[i].due = nil }
        func digits(_ s: String?) -> String { (s ?? "").filter(\.isNumber) }
        if let p = e.contact.phone, !phones.contains(where: { digits($0) == digits(p) }) {
            e.contact.phone = phones.count == 1 && e.urgency != .suspicious ? phones[0] : nil
        } else if e.contact.phone == nil, phones.count == 1, e.urgency != .suspicious {
            e.contact.phone = phones[0]
        }
        return e
    }
}
