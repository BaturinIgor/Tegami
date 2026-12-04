import Foundation
import StoreKit
import SwiftUI
import FirebaseAnalytics
import FirebaseAppCheck
import FirebaseCore

/// Firebase (free Spark plan) is needed for two things: App Check + anonymous Auth tokens for the Tegami server, and analytics.
/// Without GoogleService-Info.plist the app still runs, but scanning is off (screenshot mode, CI tests).
enum FirebaseSetup {
    private(set) static var isConfigured = false

    static func configure() {
        guard !Screenshots.isActive, !isConfigured,
              let path = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              // A broken plist would crash in configure(); without it there's simply no Firebase.
              let options = FirebaseOptions(contentsOfFile: path) else { return }
        #if DEBUG || targetEnvironment(simulator)
        // Prints a debug token to the Xcode console: add it in Firebase -> App Check -> Manage debug tokens.
        AppCheck.setAppCheckProviderFactory(AppCheckDebugProviderFactory())
        #else
        AppCheck.setAppCheckProviderFactory(AppAttestFactory())
        #endif
        FirebaseApp.configure(options: options)
        isConfigured = true
    }
}

final class AppAttestFactory: NSObject, AppCheckProviderFactory {
    func createProvider(with app: FirebaseApp) -> AppCheckProvider? {
        AppAttestProvider(app: app)
    }
}

/// Anonymous product analytics (same scheme as the other apps).
///
/// - Never contains letter text, sender names, amounts or dates: only enum values, counts and timings.
/// - User property `build_type` (debug / testflight / appstore) is set right after configure and before the first
///   event. DevDash keeps only `appstore`.
/// - Debug, the simulator, TestFlight and screenshot mode send nothing; `-AnalyticsDebug` forces sending.
/// - Opt-out switch in Settings. No IDFA (FirebaseAnalyticsCore), IDFV and ad signals off in Info.plist.
@MainActor
final class Analytics {
    static let shared = Analytics()
    static let optOutKey = "analyticsOptOut"

    private let defaults = UserDefaults.standard
    private(set) var active = false
    private(set) var recent: [(name: String, params: [String: Any])] = []
    private var screenStack: [String] = []

    private enum Key {
        static let installSent = "analytics.installSent"
        static let firstSeen = "analytics.firstSeen"
        static let activeDay = "analytics.activeDay"
    }

    static var isDebugBuild: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }

    static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        true
        #else
        false
        #endif
    }

    static var isTestFlight: Bool { Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt" }

    static func sends(isDebug: Bool, isSimulator: Bool, isTestFlight: Bool, forced: Bool) -> Bool {
        forced || (!isDebug && !isSimulator && !isTestFlight)
    }

    enum BuildType: String {
        case debug, testflight, appstore
        static func make(isDebug: Bool, isSimulator: Bool, isSandbox: Bool) -> BuildType {
            if isDebug || isSimulator { return .debug }
            return isSandbox ? .testflight : .appstore
        }
    }

    var isUserEnabled: Bool { !defaults.bool(forKey: Self.optOutKey) }

    func start() {
        if defaults.object(forKey: Key.firstSeen) == nil { defaults.set(Date(), forKey: Key.firstSeen) }
        guard FirebaseSetup.isConfigured else { return }
        let allowed = Self.sends(isDebug: Self.isDebugBuild, isSimulator: Self.isSimulator, isTestFlight: Self.isTestFlight,
                                 forced: ProcessInfo.processInfo.arguments.contains("-AnalyticsDebug"))
        // build_type first, before any event (global rule for all apps).
        let type = BuildType.make(isDebug: Self.isDebugBuild, isSimulator: Self.isSimulator, isSandbox: Self.isTestFlight)
        FirebaseAnalytics.Analytics.setUserProperty(type.rawValue, forName: "build_type")
        active = allowed && isUserEnabled
        FirebaseAnalytics.Analytics.setAnalyticsCollectionEnabled(active)
        if active { setUserProperties() }
        Task {
            let sandbox: Bool
            if let result = try? await AppTransaction.shared {
                switch result {
                case .verified(let t), .unverified(let t, _): sandbox = t.environment != .production
                }
            } else {
                sandbox = Self.isTestFlight
            }
            let refined = BuildType.make(isDebug: Self.isDebugBuild, isSimulator: Self.isSimulator, isSandbox: sandbox)
            FirebaseAnalytics.Analytics.setUserProperty(refined.rawValue, forName: "build_type")
        }
    }

    private func setUserProperties() {
        if let first = defaults.object(forKey: Key.firstSeen) as? Date {
            FirebaseAnalytics.Analytics.setUserProperty(Self.weekKey(first), forName: "first_seen_week")
        }
        FirebaseAnalytics.Analytics.setUserProperty(Locale.current.language.languageCode?.identifier ?? "?", forName: "app_language")
        FirebaseAnalytics.Analytics.setUserProperty(ExplainLanguage.current.code, forName: "explain_language")
    }

    func setPlan(_ plan: String) {
        guard active else { return }
        FirebaseAnalytics.Analytics.setUserProperty(plan, forName: "plan")
    }

    func setExplainLanguage(_ code: String) {
        guard active else { return }
        FirebaseAnalytics.Analytics.setUserProperty(code, forName: "explain_language")
    }

    func setEnabled(_ enabled: Bool) {
        defaults.set(!enabled, forKey: Self.optOutKey)
        guard FirebaseSetup.isConfigured else { return }
        active = enabled && Self.sends(isDebug: Self.isDebugBuild, isSimulator: Self.isSimulator, isTestFlight: Self.isTestFlight,
                                       forced: ProcessInfo.processInfo.arguments.contains("-AnalyticsDebug"))
        FirebaseAnalytics.Analytics.setAnalyticsCollectionEnabled(active)
        if active { setUserProperties() } else { FirebaseAnalytics.Analytics.resetAnalyticsData() }
    }

    func appBecameActive(openLetters: Int) {
        if !defaults.bool(forKey: Key.installSent) {
            defaults.set(true, forKey: Key.installSent)
            log("app_installed")
        }
        let today = Self.dayKey(.now)
        guard defaults.string(forKey: Key.activeDay) != today else { return }
        defaults.set(today, forKey: Key.activeDay)
        var params: [String: Any] = ["open_letters": openLetters]
        if let first = defaults.object(forKey: Key.firstSeen) as? Date {
            params["days_since_first_seen"] = max(0, Calendar.current.dateComponents([.day], from: first, to: .now).day ?? 0)
        }
        log("active_day", params)
    }

    func screenAppeared(_ screen: String) {
        screenStack.removeAll { $0 == screen }
        screenStack.append(screen)
        guard active else { return }
        FirebaseAnalytics.Analytics.logEvent(AnalyticsEventScreenView, parameters: [
            AnalyticsParameterScreenName: screen, AnalyticsParameterScreenClass: screen,
        ])
    }

    func screenDisappeared(_ screen: String) {
        screenStack.removeAll { $0 == screen }
    }

    func purchase(_ product: Product) {
        log("purchase", [
            "value": NSDecimalNumber(decimal: product.price).doubleValue,
            "currency": product.priceFormatStyle.currencyCode,
            "item_id": product.id,
        ])
    }

    func log(_ name: String, _ payload: [String: Any] = [:]) {
        recent.append((name, payload))
        if recent.count > 200 { recent.removeFirst(recent.count - 200) }
        #if DEBUG
        print("[analytics]", name, payload)
        #endif
        guard active else { return }
        var payload = payload
        if let screen = screenStack.last { payload["screen"] = screen }
        FirebaseAnalytics.Analytics.logEvent(Self.firebaseName(name), parameters: Self.firebaseParameters(payload))
    }

    /// "scanStarted" and "scan.started" become "scan_started": letters, digits and _, up to 40 characters.
    static func firebaseName(_ name: String) -> String {
        var result = ""
        var previous: Character = "_"
        for char in name {
            defer { previous = char }
            if char == "." || char == "-" || char == " " {
                if !result.hasSuffix("_") { result.append("_") }
            } else if char.isUppercase {
                if !result.isEmpty && !result.hasSuffix("_") && (previous.isLowercase || previous.isNumber) { result.append("_") }
                result.append(contentsOf: char.lowercased())
            } else if char.isLetter || char.isNumber || char == "_" {
                result.append(char)
            }
        }
        while let first = result.first, !first.isLetter { result.removeFirst() }
        return String(result.prefix(40))
    }

    /// At most 25 parameters, strings up to 100 characters, flags as 0/1.
    static func firebaseParameters(_ payload: [String: Any]) -> [String: Any] {
        var result: [String: Any] = [:]
        for (key, value) in payload.sorted(by: { $0.key < $1.key }).prefix(25) {
            let name = firebaseName(key)
            switch value {
            case let flag as Bool: result[name] = flag ? 1 : 0
            case let number as Int: result[name] = number
            case let number as Double: result[name] = number
            case let text as String: result[name] = String(text.prefix(100))
            default: continue
            }
        }
        return result
    }

    static func weekKey(_ date: Date) -> String {
        var calendar = Calendar(identifier: .iso8601)
        calendar.timeZone = .current
        let parts = calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: date)
        return String(format: "%04d-W%02d", parts.yearForWeekOfYear ?? 0, parts.weekOfYear ?? 0)
    }

    static func dayKey(_ date: Date) -> String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

extension View {
    /// Marks a screen as shown (screen_view).
    func analyticsScreen(_ screen: String) -> some View {
        onAppear { Analytics.shared.screenAppeared(screen) }
            .onDisappear { Analytics.shared.screenDisappeared(screen) }
    }
}

/// Screenshot mode for App Store images: `-Screenshots <home|result|steps|counter|scam|vi|paywall>`, sample data, no network.
enum Screenshots {
    static var isActive: Bool { ProcessInfo.processInfo.arguments.contains("-Screenshots") }
    /// Screenshots are taken "on June 27, 2026": three days before the sample's first payment date.
    static var today: Date {
        guard isActive else { return .now }
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return c.date(from: DateComponents(year: 2026, month: 6, day: 27, hour: 9)) ?? .now
    }
    static var scene: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-Screenshots"), i + 1 < args.count else { return nil }
        return args[i + 1]
    }
}
