import Foundation

public struct PlannedNotification: Equatable, Sendable, Identifiable {
    public let id: String
    public let title: String
    public let body: String
    public let fireDate: Date

    public init(id: String, title: String, body: String, fireDate: Date) {
        self.id = id
        self.title = title
        self.body = body
        self.fireDate = fireDate
    }
}

public enum NotificationPlanner {
    public static let maximumPendingCount = 60

    public static func plan(
        days: [PrayerDay],
        enabledPrayers: Set<PrayerTimeID>,
        districtName: String,
        now: Date,
        maximumCount: Int = maximumPendingCount
    ) -> [PlannedNotification] {
        guard !enabledPrayers.isEmpty, maximumCount > 0 else { return [] }

        let prayers = days.sorted { $0.date < $1.date }.flatMap { day in
            PrayerTimeID.allCases.compactMap { prayer -> PlannedNotification? in
                guard enabledPrayers.contains(prayer),
                      let time = PrayerClock.date(isoDate: day.date, time: day.time(for: prayer)),
                      time > now else {
                    return nil
                }
                return PlannedNotification(
                    id: "vakit-\(day.date)-\(prayer.notificationKey)",
                    title: "\(prayer.displayName) vakti",
                    body: "\(districtName) \(day.time(for: prayer))",
                    fireDate: time
                )
            }
        }.sorted {
            if $0.fireDate == $1.fireDate { return $0.id < $1.id }
            return $0.fireDate < $1.fireDate
        }

        let prayerLimit = max(0, maximumCount - 1)
        let selectedPrayers = Array(prayers.prefix(prayerLimit))
        guard let finalPrayer = selectedPrayers.last else { return [] }

        var result = selectedPrayers
        let finalDate = PrayerClock.localDateString(finalPrayer.fireDate)
        if let startOfEvening = PrayerClock.date(isoDate: finalDate, time: "21:00"),
           let endOfEvening = PrayerClock.date(isoDate: finalDate, time: "23:45") {
            let afterLastPrayer = finalPrayer.fireDate.addingTimeInterval(20 * 60)
            let evening = min(max(startOfEvening, afterLastPrayer), endOfEvening)
            guard evening > now else { return result }
            result.append(
                PlannedNotification(
                    id: "vakit-guncelle-\(finalDate)",
                    title: "Vakitleri güncelleyin",
                    body: "Vakitleri güncellemek için uygulamayı açın",
                    fireDate: evening
                )
            )
        }
        return Array(result.prefix(maximumCount))
    }
}
