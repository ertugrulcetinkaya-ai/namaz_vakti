import SwiftUI
import WidgetKit

private struct PrayerWidgetEntry: TimelineEntry {
    let date: Date
    let schedule: PrayerWidgetScheduleEntry

    init(schedule: PrayerWidgetScheduleEntry) {
        date = schedule.date
        self.schedule = schedule
    }

    static var placeholder: PrayerWidgetEntry {
        let now = Date()
        let day = PrayerDay(
            date: PrayerClock.localDateString(now),
            imsak: "05:42",
            sunrise: "07:08",
            dhuhr: "12:24",
            asr: "15:18",
            maghrib: "17:39",
            isha: "19:00"
        )
        let next = PrayerClock.nextPrayer(in: [day], after: now)
        return PrayerWidgetEntry(
            schedule: PrayerWidgetScheduleEntry(
                date: now,
                districtID: "",
                districtName: "Ankara, Çankaya",
                day: day,
                nextPrayer: next?.prayer,
                nextPrayerDate: next?.date,
                isOffline: false
            )
        )
    }
}

private final class TimelineProviderCallback<Value>: @unchecked Sendable {
    private let callback: (Value) -> Void

    init(_ callback: @escaping (Value) -> Void) {
        self.callback = callback
    }

    @MainActor
    func call(_ value: Value) {
        callback(value)
    }
}

private struct PrayerWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerWidgetEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerWidgetEntry) -> Void) {
        let callback = TimelineProviderCallback(completion)
        Task { @MainActor in
            let entries = await loadEntries(now: Date())
            callback.call(entries.first.map(PrayerWidgetEntry.init(schedule:)) ?? .placeholder)
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerWidgetEntry>) -> Void) {
        let callback = TimelineProviderCallback(completion)
        Task { @MainActor in
            let schedules = await loadEntries(now: Date())
            let entries = schedules.map(PrayerWidgetEntry.init(schedule:))
            callback.call(Timeline(entries: entries, policy: .atEnd))
        }
    }

    @MainActor
    private func loadEntries(now: Date) async -> [PrayerWidgetScheduleEntry] {
        let selectedDistrictID = SettingsStore().selectedDistrictID
        guard let catalog = try? DistrictCatalog(bundle: .main),
              let district = catalog.district(id: selectedDistrictID) else {
            return PrayerWidgetTimelineBuilder.makeEntries(snapshot: nil, district: nil, now: now)
        }
        let snapshot = await PrayerRepository().cachedSnapshot(districtID: district.id)
        return PrayerWidgetTimelineBuilder.makeEntries(
            snapshot: snapshot,
            district: district,
            now: now,
            horizonDays: 2
        )
    }
}

private struct PrayerTimesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NamazVaktiPrayerTimes", provider: PrayerWidgetProvider()) { entry in
            PrayerWidgetView(entry: entry.schedule)
        }
        .configurationDisplayName("Namaz Vakti")
        .description("Sıradaki vakti ve günlük namaz saatlerini gösterir.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular])
    }
}

@main
struct NamazVaktiWidgetBundle: WidgetBundle {
    var body: some Widget {
        PrayerTimesWidget()
    }
}
