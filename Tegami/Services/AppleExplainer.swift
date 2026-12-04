import CoreGraphics
import Foundation
import Vision
#if canImport(FoundationModels)
import FoundationModels
#endif

/// Experiment: explain a letter with Apple's own models instead of Claude. No server, no per-letter cost.
/// Plain Foundation + Vision + FoundationModels so the same file also builds into tools/apple-eval (a macOS CLI).
enum AppleEngine: String, CaseIterable, Identifiable {
    /// Cloud photo engine, falling back to on-device text when the cloud can't answer.
    case auto
    /// Apple's server model (Private Cloud Compute) reads the photo itself. iOS 27, per-user quota set by Apple.
    case cloudImage = "cloud_image"
    /// Apple's server model gets the text that Vision read from the photo.
    case cloudText = "cloud_text"
    /// On-device model gets the text that Vision read from the photo. Works offline.
    case deviceText = "device_text"
    /// On-device model reads the photo itself.
    case deviceImage = "device_image"

    var id: String { rawValue }
    var title: String {
        switch self {
        case .auto: "Apple Intelligence"
        case .cloudImage: "Apple cloud · photo"
        case .cloudText: "Apple cloud · text"
        case .deviceText: "On-device · text"
        case .deviceImage: "On-device · photo"
        }
    }
    var usesCloud: Bool { self == .cloudImage || self == .cloudText }
    var usesOCR: Bool { self == .cloudText || self == .deviceText }
}

extension AppleEngine {
    /// Empty = Claude (default). Set from Settings → Experimental.
    static let storageKey = "appleEngine"
    static var selected: AppleEngine? { AppleEngine(rawValue: UserDefaults.standard.string(forKey: storageKey) ?? "") }
}

enum AppleExplainerError: Error, Equatable {
    case unavailable(String)
    case languageNotSupported
    case quotaReached
    case offline
    case tooLong
    case refused
    case failed(String)
}

/// Text recognition with Vision. Japanese plus English, lines top to bottom.
enum LetterOCR {
    static func text(from images: [CGImage]) throws -> String {
        try images.enumerated().map { index, image in
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["ja-JP", "en-US"]
            request.usesLanguageCorrection = true
            try VNImageRequestHandler(cgImage: image).perform([request])
            let lines = (request.results ?? [])
                .sorted { a, b in
                    // Same row (within half a line height): left to right; otherwise top to bottom.
                    let dy = a.boundingBox.midY - b.boundingBox.midY
                    if abs(dy) > min(a.boundingBox.height, b.boundingBox.height) / 2 { return dy > 0 }
                    return a.boundingBox.minX < b.boundingBox.minX
                }
                .compactMap { $0.topCandidates(1).first?.string }
            return (images.count > 1 ? "--- Page \(index + 1) ---\n" : "") + lines.joined(separator: "\n")
        }
        .joined(separator: "\n\n")
    }
}

// The iOS 27 FoundationModels API (Private Cloud Compute, image attachments) needs the Xcode 27 SDK (Swift 6.4).
// Built with an older Xcode (e.g. on CI runners), the Apple engines compile to the stub below and report "unavailable".
#if canImport(FoundationModels) && compiler(>=6.4)

@available(iOS 27.0, macOS 27.0, *)
@Generable
struct AppleExplanation {
    @Generable enum Category {
        case resident_tax, income_tax, health_insurance, pension, immigration, my_number, city_office, school_childcare
        case medical, utility, housing, employment, bank_card, court_police, delivery, advertising, other
    }
    @Generable enum Urgency { case pay, act, reply, keep, info, suspicious }
    @Generable enum Confidence { case high, medium, low }

    @Generable struct Amount {
        @Guide(description: "What the amount is for, in the target language") var label: String
        @Guide(description: "Amount in yen, digits only, exactly as printed") var yen: Int
        @Guide(description: "Due date YYYY-MM-DD if printed, else empty") var due: String
    }
    @Generable struct Step {
        @Guide(description: "Short action, in the target language") var title: String
        @Guide(description: "How to do it, in the target language") var detail: String
    }
    @Generable struct Term {
        @Guide(description: "Japanese word as printed") var ja: String
        @Guide(description: "Hiragana, then romaji in parentheses") var reading: String
        @Guide(description: "Meaning in the target language") var meaning: String
    }

    @Guide(description: "false if the image is not a readable letter") var readable: Bool
    @Guide(description: "true if sent by a government office, public body or real company") var isOfficial: Bool
    @Guide(description: "Sender in the target language") var senderName: String
    @Guide(description: "Sender exactly as printed in Japanese") var senderNameJa: String
    @Guide(description: "What kind of document this is, in the target language, a few words") var docType: String
    @Guide(description: "Document title exactly as printed in Japanese") var titleJa: String
    var category: Category
    @Guide(description: "pay: money must be paid. act: a visit, form or procedure is required. reply: send something back. keep: keep this document. info: nothing to do. suspicious: signs of a scam.")
    var urgency: Urgency
    @Guide(description: "2-4 short sentences in the target language: what this is and what to do by when")
    var summary: String
    @Guide(description: "Main deadline YYYY-MM-DD (Gregorian) if printed, else empty") var deadlineDate: String
    @Guide(description: "What must be done by the deadline, in the target language, else empty") var deadlineWhat: String
    @Guide(description: "Amounts printed on the letter", .maximumCount(6)) var amounts: [Amount]
    @Guide(description: "Concrete actions in order; empty if nothing to do", .maximumCount(6)) var steps: [Step]
    @Guide(description: "Things to bring or prepare, in the target language", .maximumCount(6)) var bringItems: [String]
    @Guide(description: "Office to contact, in the target language, else empty") var contactOffice: String
    @Guide(description: "Phone number exactly as printed, else empty") var contactPhone: String
    @Guide(description: "Address exactly as printed in Japanese, else empty") var contactAddressJa: String
    @Guide(description: "What happens if ignored, in the target language, else empty") var ifIgnored: String
    @Guide(description: "Important Japanese words on the letter", .maximumCount(5)) var keyTerms: [Term]
    @Guide(description: "One polite Japanese sentence the person can show at the office counter about this letter")
    var counterPhrase: Term
    @Guide(description: "Translation of the whole letter into the target language") var fullTranslation: String
    @Guide(description: "Anything that could not be read or is unclear, in the target language", .maximumCount(5))
    var uncertain: [String]
    var confidence: Confidence
}

@available(iOS 27.0, macOS 27.0, *)
enum AppleExplainer {
    static let instructions = """
    You help foreigners living in Japan understand official mail: letters from city and ward offices, the tax office, \
    pension and health insurance offices, immigration, schools, employers, utilities, banks and courts.
    Answer in the target language, except fields that say Japanese.
    Rules:
    - Accuracy first. Copy amounts, dates, phone numbers and office names exactly from the letter. Never invent a deadline, \
    amount, phone number or address that is not printed: leave it empty.
    - Japanese era dates: 令和N年 = year 2018 + N. Write dates as YYYY-MM-DD.
    - Write for an adult who does not read Japanese and does not know Japanese bureaucracy. Short sentences, no jargon; \
    explain each Japanese institution the first time you name it.
    - Steps are concrete actions in order: where to go, what to fill in, how to pay (convenience store, bank, payment app), what to keep.
    - If the letter mentions an exemption, reduction, deferral or installments (減免, 猶予, 分割), say so.
    - urgency suspicious only for real scam signs: payment to a personal account, gift cards, threats of immediate arrest, \
    contacts that do not match the named office.
    - List anything you could not read in uncertain and lower confidence. Do not guess.
    """

    struct Result {
        var explanation: Explanation
        var seconds: Double
        var ocrText: String?
    }

    /// Whether the chosen engine can run here, and if not, why.
    static func availability(_ engine: AppleEngine) -> String? {
        if engine == .auto { return availability(.cloudImage) == nil ? nil : availability(.deviceText) }
        if engine.usesCloud {
            switch PrivateCloudComputeLanguageModel().availability {
            case .available: return nil
            case .unavailable(let reason): return "\(reason)"
            }
        }
        switch SystemLanguageModel.default.availability {
        case .available: return nil
        case .unavailable(let reason): return "\(reason)"
        }
    }

    /// Whether the engine's model can write in this language (Apple's models cover fewer languages than Claude).
    static func supports(_ engine: AppleEngine, languageCode: String) async -> Bool {
        let locale = Locale(identifier: languageCode == "ja-easy" ? "ja" : languageCode)
        if engine == .auto {
            if await supports(.cloudImage, languageCode: languageCode) { return true }
            return await supports(.deviceText, languageCode: languageCode)
        }
        if engine.usesCloud { return (try? await PrivateCloudComputeLanguageModel().supportsLocale(locale)) ?? false }
        return SystemLanguageModel.default.supportsLocale(locale)
    }

    /// Loads the model ahead of time (call when the scan screen opens): the first answer then starts sooner.
    static func prewarm(_ engine: AppleEngine) {
        let resolved = engine == .auto ? (availability(.cloudImage) == nil ? AppleEngine.cloudImage : .deviceText) : engine
        guard availability(resolved) == nil else { return }
        session(for: resolved).prewarm()
    }

    /// `useFacts`: put the dates, amounts and phones found by OCR into the prompt and drop answers the letter does not contain.
    /// `.auto` uses Apple's server model reading the photo, and the on-device model when the server is out of reach,
    /// over Apple's quota or does not support the language.
    static func explain(images: [CGImage], engine: AppleEngine, languageName: String, languageCode: String, today: String,
                        useFacts: Bool = true) async throws -> Result {
        guard engine == .auto else {
            return try await explainOnce(images: images, engine: engine, languageName: languageName, languageCode: languageCode,
                                         today: today, useFacts: useFacts)
        }
        do {
            return try await explainOnce(images: images, engine: .cloudImage, languageName: languageName, languageCode: languageCode,
                                         today: today, useFacts: useFacts)
        } catch let error as AppleExplainerError {
            switch error {
            case .unavailable, .quotaReached, .offline, .languageNotSupported, .failed:
                return try await explainOnce(images: images, engine: .deviceText, languageName: languageName,
                                             languageCode: languageCode, today: today, useFacts: useFacts)
            case .tooLong, .refused:
                throw error
            }
        }
    }

    private static func session(for engine: AppleEngine) -> LanguageModelSession {
        engine.usesCloud
            ? LanguageModelSession(model: PrivateCloudComputeLanguageModel(), instructions: instructions)
            : LanguageModelSession(model: SystemLanguageModel.default, instructions: instructions)
    }

    private static func explainOnce(images: [CGImage], engine: AppleEngine, languageName: String, languageCode: String,
                                    today: String, useFacts: Bool) async throws -> Result {
        if let reason = availability(engine) { throw AppleExplainerError.unavailable(reason) }
        if !(await supports(engine, languageCode: languageCode)) { throw AppleExplainerError.languageNotSupported }
        let started = Date()
        // OCR runs for every engine: the photo engines use it only to check facts.
        let recognized = (engine.usesOCR || useFacts) ? try LetterOCR.text(from: images) : nil
        let facts = useFacts ? recognized.map(LetterFacts.init(text:)) : nil
        var task = "Target language: \(languageName) (\(languageCode)). Today in Japan: \(today). Explain this letter."
        if let hint = facts?.promptHint, !hint.isEmpty { task += "\n\n" + hint }

        // The on-device model has a small context: a long letter is retried with its text cut to fit.
        var limits: [Int?] = [nil]
        if engine.usesOCR, let count = recognized?.count, count > 1500 { limits += [count * 6 / 10, count * 35 / 100] }
        var lastError: Error = AppleExplainerError.tooLong
        for limit in limits {
            let prompt: Prompt
            if engine.usesOCR, var text = recognized {
                if let limit, text.count > limit { text = String(text.prefix(limit)) + "\n[… rest of the letter cut for length]" }
                prompt = Prompt { task; "Text of the letter (read by OCR, may contain errors):\n\(text)" }
            } else {
                let attachments = images.map { Attachment($0) }
                prompt = Prompt { task; attachments }
            }
            do {
                let response = try await session(for: engine).respond(to: prompt, generating: AppleExplanation.self,
                                                                       options: GenerationOptions(temperature: 0))
                var explanation = convert(response.content)
                if limit != nil {
                    explanation.uncertain.append("The letter was long: only its first part was read.")
                    if explanation.confidence == .high { explanation.confidence = .medium }
                }
                if let facts { explanation = facts.check(explanation) }
                return Result(explanation: explanation, seconds: Date().timeIntervalSince(started), ocrText: recognized)
            } catch let error as LanguageModelError {
                if case .contextSizeExceeded = error { lastError = AppleExplainerError.tooLong; continue }
                throw map(error)
            } catch let error as PrivateCloudComputeLanguageModel.Error {
                throw map(error)
            }
        }
        throw lastError
    }

    private static func map(_ error: PrivateCloudComputeLanguageModel.Error) -> AppleExplainerError {
        switch error {
        case .quotaLimitReached: .quotaReached
        case .networkFailure: .offline
        case .serviceUnavailable: .unavailable("serviceUnavailable")
        default: .failed("\(error)")
        }
    }

    private static func map(_ error: LanguageModelError) -> AppleExplainerError {
        switch error {
        case .contextSizeExceeded: .tooLong
        case .unsupportedLanguageOrLocale: .languageNotSupported
        case .guardrailViolation, .refusal: .refused
        default: .failed("\(error)")
        }
    }

    /// Answers a follow-up question from the explanation (not the photo): Apple's server model if it can, else on-device.
    static func answer(_ question: String, about e: Explanation, history: [(q: String, a: String)],
                       languageName: String, languageCode: String) async throws -> (text: String, engine: AppleEngine) {
        var engine = AppleEngine.deviceText
        if availability(.cloudText) == nil, await supports(.cloudText, languageCode: languageCode) { engine = .cloudText }
        if let reason = availability(engine) { throw AppleExplainerError.unavailable(reason) }
        if !(await supports(engine, languageCode: languageCode)) { throw AppleExplainerError.languageNotSupported }
        // A compact digest: the on-device model's context is small.
        var facts = ["What it is: \(e.docType) from \(e.sender.name) (\(e.sender.nameJa))", "Summary: \(e.summary)"]
        if let d = e.deadline.date { facts.append("Deadline: \(d) — \(e.deadline.what ?? "")") }
        if !e.amounts.isEmpty { facts.append("Amounts: " + e.amounts.map { "\($0.label) ¥\($0.yen)\($0.due.map { " due \($0)" } ?? "")" }.joined(separator: "; ")) }
        if !e.steps.isEmpty { facts.append("Steps: " + e.steps.map { "\($0.title): \($0.detail)" }.joined(separator: " | ")) }
        if let phone = e.contact.phone { facts.append("Contact: \(e.contact.office ?? "") \(phone) \(e.contact.hours ?? "")") }
        if let ignored = e.ifIgnored { facts.append("If ignored: \(ignored)") }
        facts.append("Letter text (translated): " + String(e.fullTranslation.prefix(engine.usesCloud ? 6000 : 1500)))
        let rules = """
        You help a foreigner in Japan with one official letter. Answer in \(languageName) in 2-5 short sentences. \
        Use only the facts below for amounts, dates, phone numbers and offices; never invent them. General knowledge of \
        Japanese offices and payments is fine, but say when it depends on the city and suggest asking the office. \
        Not legal or tax advice.
        """
        let session = engine.usesCloud
            ? LanguageModelSession(model: PrivateCloudComputeLanguageModel(), instructions: rules)
            : LanguageModelSession(model: SystemLanguageModel.default, instructions: rules)
        let earlier = history.suffix(3).map { "Q: \($0.q)\nA: \($0.a)" }.joined(separator: "\n")
        let prompt = facts.joined(separator: "\n") + (earlier.isEmpty ? "" : "\n\nEarlier questions:\n" + earlier)
            + "\n\nQuestion: \(question)"
        do {
            let response = try await session.respond(to: prompt, options: GenerationOptions(temperature: 0.2))
            return (response.content.trimmingCharacters(in: .whitespacesAndNewlines), engine)
        } catch let error as LanguageModelError {
            throw map(error)
        } catch let error as PrivateCloudComputeLanguageModel.Error {
            throw map(error)
        }
    }

    static func convert(_ a: AppleExplanation) -> Explanation {
        func opt(_ s: String) -> String? { s.trimmingCharacters(in: .whitespaces).isEmpty ? nil : s }
        return Explanation(
            readable: a.readable, isOfficial: a.isOfficial,
            sender: .init(name: a.senderName, nameJa: a.senderNameJa),
            docType: a.docType, titleJa: a.titleJa,
            category: "\(a.category)", urgency: Explanation.Urgency(rawValue: "\(a.urgency)") ?? .info,
            summary: a.summary,
            deadline: .init(date: opt(a.deadlineDate), what: opt(a.deadlineWhat)),
            amounts: a.amounts.map { .init(label: $0.label, yen: $0.yen, due: opt($0.due)) },
            steps: a.steps.map { .init(title: $0.title, detail: $0.detail) },
            bringItems: a.bringItems,
            contact: .init(office: opt(a.contactOffice), officeJa: nil, phone: opt(a.contactPhone),
                           addressJa: opt(a.contactAddressJa), hours: nil),
            ifIgnored: opt(a.ifIgnored),
            keyTerms: a.keyTerms.map { .init(ja: $0.ja, reading: $0.reading, meaning: $0.meaning) },
            counterPhrase: .init(ja: a.counterPhrase.ja, reading: a.counterPhrase.reading, meaning: a.counterPhrase.meaning),
            fullTranslation: a.fullTranslation, uncertain: a.uncertain,
            confidence: Explanation.Confidence(rawValue: "\(a.confidence)") ?? .low)
    }
}
#else

@available(iOS 27.0, macOS 27.0, *)
enum AppleExplainer {
    struct Result {
        var explanation: Explanation
        var seconds: Double
        var ocrText: String?
    }

    static func availability(_ engine: AppleEngine) -> String? { "sdkTooOld" }
    static func supports(_ engine: AppleEngine, languageCode: String) async -> Bool { false }
    static func prewarm(_ engine: AppleEngine) {}

    static func explain(images: [CGImage], engine: AppleEngine, languageName: String, languageCode: String, today: String,
                        useFacts: Bool = true) async throws -> Result {
        throw AppleExplainerError.unavailable("sdkTooOld")
    }

    static func answer(_ question: String, about e: Explanation, history: [(q: String, a: String)],
                       languageName: String, languageCode: String) async throws -> (text: String, engine: AppleEngine) {
        throw AppleExplainerError.unavailable("sdkTooOld")
    }
}
#endif
