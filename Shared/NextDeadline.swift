import Foundation

/// The nearest open deadline, written by the app and read by the widget through the shared App Group.
/// Only what the widget shows: the letter's title in the explanation language, its date and how many more are waiting.
struct NextDeadline: Codable, Equatable {
    var title: String
    var what: String?
    var date: Date
    var isPayment: Bool
    var moreCount: Int

    static let appGroup = "group.com.tegami.tegami"
    private static let key = "widget.nextDeadline"

    static func load() -> NextDeadline? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(NextDeadline.self, from: data)
    }

    /// Returns true when the stored value changed (then the widget needs a reload).
    @discardableResult
    static func save(_ value: NextDeadline?) -> Bool {
        guard let defaults = UserDefaults(suiteName: appGroup) else { return false }
        guard value != load() else { return false }
        if let value, let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
        return true
    }

    /// Whole days from `now` to the deadline, Tokyo calendar (deadlines are Japanese dates).
    static func daysLeft(until date: Date, now: Date = .now) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
    }
}
