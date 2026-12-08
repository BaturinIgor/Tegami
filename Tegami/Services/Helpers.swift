import Foundation
import StoreKit
import SwiftUI
import UIKit
import UserNotifications

/// Language of the explanation. Independent of the app's UI language: the UI has 21 localizations (project.yml),
/// explanations come in any of these, including languages iOS has no UI for (Nepali, Burmese, Sinhala…).
struct ExplainLanguage: Identifiable, Hashable {
    let code: String
    let englishName: String
    let nativeName: String
    var id: String { code }

    static let storageKey = "explainLanguage"

    /// Ordered by the largest foreign communities in Japan.
    static let all: [ExplainLanguage] = [
        .init(code: "en", englishName: "English", nativeName: "English"),
        .init(code: "zh-Hans", englishName: "Chinese (Simplified)", nativeName: "简体中文"),
        .init(code: "vi", englishName: "Vietnamese", nativeName: "Tiếng Việt"),
        .init(code: "ko", englishName: "Korean", nativeName: "한국어"),
        .init(code: "fil", englishName: "Filipino", nativeName: "Filipino / Tagalog"),
        .init(code: "pt-BR", englishName: "Portuguese (Brazil)", nativeName: "Português"),
        .init(code: "ne", englishName: "Nepali", nativeName: "नेपाली"),
        .init(code: "id", englishName: "Indonesian", nativeName: "Bahasa Indonesia"),
        .init(code: "my", englishName: "Burmese", nativeName: "မြန်မာ"),
        .init(code: "zh-Hant", englishName: "Chinese (Traditional)", nativeName: "繁體中文"),
        .init(code: "th", englishName: "Thai", nativeName: "ไทย"),
        .init(code: "si", englishName: "Sinhala", nativeName: "සිංහල"),
        .init(code: "es", englishName: "Spanish", nativeName: "Español"),
        .init(code: "hi", englishName: "Hindi", nativeName: "हिन्दी"),
        .init(code: "bn", englishName: "Bengali", nativeName: "বাংলা"),
        .init(code: "ur", englishName: "Urdu", nativeName: "اردو"),
        .init(code: "mn", englishName: "Mongolian", nativeName: "Монгол"),
        .init(code: "uz", englishName: "Uzbek", nativeName: "Oʻzbek"),
        .init(code: "ru", englishName: "Russian", nativeName: "Русский"),
        .init(code: "uk", englishName: "Ukrainian", nativeName: "Українська"),
        .init(code: "fr", englishName: "French", nativeName: "Français"),
        .init(code: "de", englishName: "German", nativeName: "Deutsch"),
        .init(code: "ja-easy", englishName: "Easy Japanese", nativeName: "やさしい にほんご"),
    ]

    static func find(_ code: String) -> ExplainLanguage? { all.first { $0.code == code } }

    /// Locale for dates and numbers in an explanation. "Easy Japanese" is plain Japanese.
    static func locale(for code: String) -> Locale {
        Locale(identifier: code == "ja-easy" ? "ja" : code)
    }

    /// The saved choice, or the first device language we support, or English.
    static var current: ExplainLanguage {
        if let saved = UserDefaults.standard.string(forKey: storageKey), let lang = find(saved) { return lang }
        return guess(from: Locale.preferredLanguages)
    }

    static func guess(from preferred: [String]) -> ExplainLanguage {
        for identifier in preferred {
            let locale = Locale(identifier: identifier)
            let lang = locale.language.languageCode?.identifier ?? ""
            if lang == "ja" { continue }
            if lang == "zh" {
                let script = locale.language.script?.identifier
                let region = locale.region?.identifier
                return find(script == "Hant" || region == "TW" || region == "HK" ? "zh-Hant" : "zh-Hans")!
            }
            if lang == "pt" { return find("pt-BR")! }
            if lang == "tl" { return find("fil")! }
            if let match = find(lang) { return match }
        }
        return find("en")!
    }
}

/// Local reminders before a deadline. Permission is asked only when the person taps "Remind me".
enum Reminders {
    @MainActor
    static func schedule(letterID: UUID, title: String, deadline: Date) async -> Bool {
        let center = UNUserNotificationCenter.current()
        let granted = (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        Analytics.shared.log("notification_permission_result", ["granted": granted])
        guard granted else { return false }
        cancel(letterID: letterID)
        for daysBefore in [3, 0] {
            guard let date = Calendar.current.date(byAdding: .day, value: -daysBefore, to: deadline), date > .now else { continue }
            let content = UNMutableNotificationContent()
            content.title = daysBefore == 0
                ? String(localized: "Due today")
                : String(localized: "Due in \(daysBefore) days")
            content.body = title
            content.sound = .default
            var parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
            parts.hour = 9
            let request = UNNotificationRequest(
                identifier: "\(letterID.uuidString)-\(daysBefore)", content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            try? await center.add(request)
        }
        return true
    }

    static func cancel(letterID: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(
            withIdentifiers: [3, 0].map { "\(letterID.uuidString)-\($0)" })
    }
}

/// Asks for a rating after real value: the 2nd explained letter, or right after setting a reminder.
/// Never during onboarding, on the paywall or after an error. Once per version, at most every 60 days.
@MainActor
enum ReviewPrompt {
    private static let defaults = UserDefaults.standard
    private enum Key {
        static let explained = "review.explained"
        static let version = "review.version"
        static let date = "review.date"
        static let negative = "review.negative"
    }

    static var currentVersion: String { Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "" }

    static func letterExplained() {
        defaults.set(defaults.integer(forKey: Key.explained) + 1, forKey: Key.explained)
    }

    /// "Not clear" on a result: no review request for 30 days, so we never ask right after a bad experience.
    static func negativeMoment() { defaults.set(Date(), forKey: Key.negative) }

    nonisolated static func allowed(explained: Int, promptedVersion: String?, currentVersion: String, lastPrompt: Date?,
                                    lastNegative: Date? = nil, now: Date = .now) -> Bool {
        guard explained >= 2, promptedVersion != currentVersion else { return false }
        if let lastPrompt, now.timeIntervalSince(lastPrompt) < 60 * 86_400 { return false }
        if let lastNegative, now.timeIntervalSince(lastNegative) < 30 * 86_400 { return false }
        return true
    }

    static func goodMoment() {
        guard !Screenshots.isActive,
              allowed(explained: defaults.integer(forKey: Key.explained), promptedVersion: defaults.string(forKey: Key.version),
                      currentVersion: currentVersion, lastPrompt: defaults.object(forKey: Key.date) as? Date,
                      lastNegative: defaults.object(forKey: Key.negative) as? Date) else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene })
                .first(where: { $0.activationState == .foregroundActive }) else { return }
            defaults.set(currentVersion, forKey: Key.version)
            defaults.set(Date(), forKey: Key.date)
            AppStore.requestReview(in: scene)
            Analytics.shared.log("review_prompt_shown")
        }
    }
}

enum Support {
    static let email = "dawnwell.app+tegami@gmail.com"
    static let privacyURL = URL(string: "https://baturinigor.github.io/Tegami/privacy")!
    static let termsURL = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
    /// Numeric Apple ID from App Store Connect -> App Information. Fill in before release.
    static let appStoreID = "6842664294"

    static var appStoreURL: URL {
        appStoreID.isEmpty ? URL(string: "https://baturinigor.github.io/Tegami/")! : URL(string: "https://apps.apple.com/app/id\(appStoreID)")!
    }

    static var appVersion: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }

    /// What the person wants to tell us; picks the mail subject and the form prompt.
    enum Kind: String, Identifiable {
        case idea, problem
        var id: String { rawValue }
    }

    static var deviceModel: String {
        if let sim = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] { return sim }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self) }
    }

    /// Technical details added under the message. Never letter content.
    @MainActor
    static var deviceInfo: String {
        [
            "Tegami \(appVersion)",
            "\(deviceModel), iOS \(UIDevice.current.systemVersion)",
            "Language: \(ExplainLanguage.current.code)",
            "Pro: \(ProStore.shared.isPro ? "yes" : "no")",
        ].joined(separator: "\n")
    }

    static func subject(_ kind: Kind) -> String {
        switch kind {
        case .idea: String(localized: "Tegami: an idea")
        case .problem: String(localized: "Tegami: something's not working")
        }
    }

    @MainActor
    static func mailURL(_ kind: Kind, message: String) -> URL? {
        var parts = URLComponents()
        parts.scheme = "mailto"
        parts.path = email
        parts.queryItems = [
            URLQueryItem(name: "subject", value: subject(kind)),
            URLQueryItem(name: "body", value: message + "\n\n\n---\n" + deviceInfo),
        ]
        return parts.url
    }

    static var writeReviewURL: URL? {
        appStoreID.isEmpty ? nil : URL(string: "https://apps.apple.com/app/id\(appStoreID)?action=write-review")
    }
}
