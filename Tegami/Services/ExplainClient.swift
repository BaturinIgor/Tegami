import Foundation
import UIKit
import FirebaseAuth
import FirebaseFunctions

enum ExplainError: Error, Equatable {
    case notConfigured, freeUsedUp, fairUse, offline, refused, server
    /// Apple Intelligence is off, still downloading, or this iPhone can't run it.
    case appleUnavailable
    /// Apple's model has no support for the chosen explanation language.
    case languageNotSupported
    /// Follow-up questions with the standard engine need Tegami Pro.
    case proOnly
}

/// Sends the photographed pages to the `explainLetter` Cloud Function. The photo is not stored on the server.
@MainActor
final class ExplainClient {
    static let shared = ExplainClient()
    static let freeRemainingKey = "scans.freeRemaining"
    /// Which model answered the last letter ("haiku" or "opus"), for analytics only.
    private(set) var lastModel: String?
    static let freeScans = 3

    /// Free explanations left, as last reported by the server (the server is the source of truth).
    var freeRemaining: Int {
        get { UserDefaults.standard.object(forKey: Self.freeRemainingKey) as? Int ?? Self.freeScans }
        set { UserDefaults.standard.set(newValue, forKey: Self.freeRemainingKey) }
    }

    func explain(pages: [UIImage], language: ExplainLanguage, transaction: String?) async throws -> Explanation {
        guard FirebaseSetup.isConfigured else { throw ExplainError.notConfigured }
        do {
            if Auth.auth().currentUser == nil { _ = try await Auth.auth().signInAnonymously() }
            var payload: [String: Any] = [
                "pages": pages.prefix(4).compactMap { Self.jpeg($0)?.base64EncodedString() },
                "languageCode": language.code,
                "languageName": "\(language.englishName) (\(language.nativeName))",
            ]
            if let transaction { payload["transaction"] = transaction }
            let callable = Functions.functions(region: "asia-northeast1").httpsCallable("explainLetter")
            callable.timeoutInterval = 180
            let result = try await callable.call(payload)
            guard let dict = result.data as? [String: Any], let raw = dict["explanation"] else { throw ExplainError.server }
            if let remaining = dict["remainingFree"] as? Int { freeRemaining = remaining }
            lastModel = dict["model"] as? String
            let data = try JSONSerialization.data(withJSONObject: raw)
            return try Explanation.decoder.decode(Explanation.self, from: data)
        } catch let error as ExplainError {
            throw error
        } catch let error as NSError {
            throw Self.map(error)
        }
    }

    /// A follow-up question about an explained letter (`askLetter`, Pro). Only the explanation is sent, not the photo.
    func ask(_ question: String, about explanation: Explanation, history: [LetterQuestion], language: ExplainLanguage,
             transaction: String?) async throws -> String {
        guard FirebaseSetup.isConfigured else { throw ExplainError.notConfigured }
        do {
            if Auth.auth().currentUser == nil { _ = try await Auth.auth().signInAnonymously() }
            let json = String(data: try Explanation.encoder.encode(explanation), encoding: .utf8) ?? "{}"
            var payload: [String: Any] = [
                "explanation": json,
                "question": question,
                "history": history.suffix(6).map { ["q": $0.question, "a": $0.answer] },
                "languageCode": language.code,
                "languageName": "\(language.englishName) (\(language.nativeName))",
            ]
            if let transaction { payload["transaction"] = transaction }
            let callable = Functions.functions(region: "asia-northeast1").httpsCallable("askLetter")
            callable.timeoutInterval = 90
            let result = try await callable.call(payload)
            guard let dict = result.data as? [String: Any], let answer = dict["answer"] as? String else { throw ExplainError.server }
            return answer
        } catch let error as ExplainError {
            throw error
        } catch let error as NSError {
            if error.domain == FunctionsErrorDomain, error.localizedDescription.contains("pro_only") { throw ExplainError.proOnly }
            throw Self.map(error)
        }
    }

    static func map(_ error: NSError) -> ExplainError {
        if error.domain == NSURLErrorDomain { return .offline }
        guard error.domain == FunctionsErrorDomain, let code = FunctionsErrorCode(rawValue: error.code) else { return .server }
        switch code {
        case .resourceExhausted:
            return error.localizedDescription.contains("pro_fair_use") ? .fairUse : .freeUsedUp
        case .failedPrecondition: return .refused
        // The function itself answers "unavailable" for model errors; real network trouble arrives as NSURLErrorDomain.
        case .unavailable, .internal: return .server
        case .deadlineExceeded: return .offline
        default: return .server
        }
    }

    /// Longest side 1800 px, JPEG ~0.7: Japanese small print stays readable, upload stays ~300-500 KB.
    static func jpeg(_ image: UIImage, maxSide: CGFloat = 1800) -> Data? {
        let size = image.size
        let scale = min(1, maxSide / max(size.width, size.height))
        let target = CGSize(width: (size.width * scale).rounded(), height: (size.height * scale).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: 0.7)
    }

    static func thumbnail(_ image: UIImage) -> Data? { jpeg(image, maxSide: 300) }
}
