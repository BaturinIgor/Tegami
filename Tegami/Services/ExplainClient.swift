import Foundation
import UIKit
import FirebaseAppCheck
import FirebaseAuth

enum ExplainError: Error, Equatable {
    case notConfigured, freeUsedUp, fairUse, offline, refused, server
    /// Apple Intelligence is off, still downloading, or this iPhone can't run it.
    case appleUnavailable
    /// Apple's model has no support for the chosen explanation language.
    case languageNotSupported
    /// Follow-up questions with the standard engine need Tegami Pro.
    case proOnly
}

/// Sends the photographed pages to the Tegami server (Cloudflare Worker, `backend/worker`). The photo is not stored there.
/// Every request carries an App Check token (only the real app) and an anonymous Firebase ID token (counts free letters).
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

    /// `TegamiServerURL` in Info.plist (build setting TEGAMI_SERVER_URL), e.g. https://tegami-api.example.workers.dev
    static var serverURL: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "TegamiServerURL") as? String,
              raw.hasPrefix("https://") else { return nil }
        return URL(string: raw)
    }

    func explain(pages: [UIImage], language: ExplainLanguage, transaction: String?) async throws -> Explanation {
        var payload: [String: Any] = [
            "pages": pages.prefix(4).compactMap { Self.jpeg($0)?.base64EncodedString() },
            "languageCode": language.code,
            "languageName": "\(language.englishName) (\(language.nativeName))",
        ]
        if let transaction { payload["transaction"] = transaction }
        let dict = try await post("v1/explain", payload, timeout: 180)
        guard let raw = dict["explanation"] else { throw ExplainError.server }
        if let remaining = dict["remainingFree"] as? Int { freeRemaining = remaining }
        lastModel = dict["model"] as? String
        do {
            return try Explanation.decoder.decode(Explanation.self, from: JSONSerialization.data(withJSONObject: raw))
        } catch {
            throw ExplainError.server
        }
    }

    /// A follow-up question about an explained letter (Pro). Only the explanation is sent, not the photo.
    func ask(_ question: String, about explanation: Explanation, history: [LetterQuestion], language: ExplainLanguage,
             transaction: String?) async throws -> String {
        let json = String(data: try Explanation.encoder.encode(explanation), encoding: .utf8) ?? "{}"
        var payload: [String: Any] = [
            "explanation": json,
            "question": question,
            "history": history.suffix(6).map { ["q": $0.question, "a": $0.answer] },
            "languageCode": language.code,
            "languageName": "\(language.englishName) (\(language.nativeName))",
        ]
        if let transaction { payload["transaction"] = transaction }
        let dict = try await post("v1/ask", payload, timeout: 90)
        guard let answer = dict["answer"] as? String else { throw ExplainError.server }
        return answer
    }

    private func post(_ path: String, _ payload: [String: Any], timeout: TimeInterval) async throws -> [String: Any] {
        guard FirebaseSetup.isConfigured, let base = Self.serverURL else { throw ExplainError.notConfigured }
        let data: Data
        let response: URLResponse
        do {
            if Auth.auth().currentUser == nil { _ = try await Auth.auth().signInAnonymously() }
            guard let user = Auth.auth().currentUser else { throw ExplainError.server }
            let idToken = try await user.getIDToken()
            let appCheck = try await AppCheck.appCheck().token(forcingRefresh: false).token
            var request = URLRequest(url: base.appendingPathComponent(path))
            request.httpMethod = "POST"
            request.timeoutInterval = timeout
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")
            request.setValue(appCheck, forHTTPHeaderField: "X-Firebase-AppCheck")
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as ExplainError {
            throw error
        } catch let error as NSError {
            // No network, timeouts, or Firebase failing to reach Google for a token.
            throw error.domain == NSURLErrorDomain || (error.userInfo[NSUnderlyingErrorKey] as? NSError)?.domain == NSURLErrorDomain
                ? ExplainError.offline : ExplainError.server
        }
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] ?? [:]
        guard status == 200 else { throw Self.map(status: status, reason: json["reason"] as? String) }
        return json
    }

    /// The server's error (status + reason, backend/worker/src/errors.ts) as something the app can explain.
    nonisolated static func map(status: Int, reason: String?) -> ExplainError {
        switch (status, reason) {
        case (429, "pro_only"): .proOnly
        case (429, "pro_fair_use"): .fairUse
        case (429, _): .freeUsedUp
        case (422, _): .refused
        case (504, _): .offline
        default: .server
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
