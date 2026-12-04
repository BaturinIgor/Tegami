import SwiftUI
import WidgetKit

struct DeadlineEntry: TimelineEntry {
    let date: Date
    let deadline: NextDeadline?
}

struct DeadlineProvider: TimelineProvider {
    func placeholder(in context: Context) -> DeadlineEntry {
        DeadlineEntry(date: .now, deadline: NextDeadline(title: "Resident tax, 1st installment", what: nil,
                                                         date: .now.addingTimeInterval(3 * 86_400), isPayment: true, moreCount: 1))
    }

    func getSnapshot(in context: Context, completion: @escaping (DeadlineEntry) -> Void) {
        completion(context.isPreview ? placeholder(in: context) : DeadlineEntry(date: .now, deadline: NextDeadline.load()))
    }

    /// The countdown changes at midnight: one entry per day for a week, then the app or the system refreshes it.
    func getTimeline(in context: Context, completion: @escaping (Timeline<DeadlineEntry>) -> Void) {
        let deadline = NextDeadline.load()
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
        let today = calendar.startOfDay(for: .now)
        let entries = [DeadlineEntry(date: .now, deadline: deadline)] + (1...7).compactMap { day in
            calendar.date(byAdding: .day, value: day, to: today).map { DeadlineEntry(date: $0, deadline: deadline) }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct DeadlineWidgetView: View {
    let entry: DeadlineEntry
    @Environment(\.widgetFamily) private var family

    var body: some View {
        Group {
            if let d = entry.deadline {
                let days = NextDeadline.daysLeft(until: d.date, now: entry.date)
                switch family {
                case .accessoryCircular:
                    VStack(spacing: 0) {
                        Image(systemName: d.isPayment ? "yensign" : "envelope")
                        Text(verbatim: days < 0 ? "!" : "\(days)").font(.title3.bold())
                    }
                case .accessoryRectangular:
                    VStack(alignment: .leading) {
                        Text(countdown(days)).font(.headline)
                        Text(verbatim: d.title).font(.caption).lineLimit(2).privacySensitive()
                    }
                default:
                    VStack(alignment: .leading, spacing: 4) {
                        Label { Text("Next deadline") } icon: { Image(systemName: d.isPayment ? "yensign.circle.fill" : "envelope.fill") }
                            .font(.caption.bold()).foregroundStyle(.secondary)
                        Text(countdown(days)).font(.title2.bold()).foregroundStyle(days <= 3 ? .orange : .primary)
                        Text(verbatim: d.title).font(.subheadline).lineLimit(family == .systemSmall ? 3 : 2).privacySensitive()
                        if family != .systemSmall, let what = d.what {
                            Text(verbatim: what).font(.caption).foregroundStyle(.secondary).lineLimit(1).privacySensitive()
                        }
                        Spacer(minLength: 0)
                        if d.moreCount > 0 { Text("+\(d.moreCount) more").font(.caption2).foregroundStyle(.secondary) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Image(systemName: "checkmark.seal").font(.title3)
                    Text("No deadlines").font(.headline)
                    if family != .accessoryRectangular && family != .accessoryCircular {
                        Text("Scan a letter in Tegami to track its deadline.").font(.caption).foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private func countdown(_ days: Int) -> LocalizedStringKey {
        if days < 0 { return "Passed" }
        if days == 0 { return "Today" }
        return "\(days) days"
    }
}

@main
struct TegamiWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NextDeadline", provider: DeadlineProvider()) { entry in
            DeadlineWidgetView(entry: entry)
        }
        .configurationDisplayName("Next deadline")
        .description("The nearest deadline from your letters.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular])
    }
}
