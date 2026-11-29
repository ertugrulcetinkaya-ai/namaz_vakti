import Foundation

public struct PrayerWidgetScheduleEntry: Equatable, Sendable {
    public let date: Date
    public let districtID: String
    public let districtName: String
    public let day: PrayerDay?
    public let nextPrayer: PrayerTimeID?
    public let nextPrayerDate: Date?
    public let isOffline: Bool

    public init(
        date: Date,
        districtID: String,
        districtName: String,
        day: PrayerDay?,
        nextPrayer: PrayerTimeID?,
        nextPrayerDate: Date?,
        isOffline: Bool
    ) {
        self.date = date
        self.districtID = districtID
        self.districtName = districtName
        self.day = day
        self.nextPrayer = nextPrayer
        self.nextPrayerDate = nextPrayerDate
        self.isOffline = isOffline
    }
}

public enum PrayerWidgetTimelineBuilder {
    public static func makeEntries(
        snapshot: PrayerSnapshot?,
        district: District?,
        now: Date,
        horizonDays: Int = 2
    ) -> [PrayerWidgetScheduleEntry] {
        guard let district else {
            return [emptyEntry(at: now, districtID: "", districtName: "İlçe seçin")]
        }
        guard let snapshot, snapshot.districtID == district.id else {
            return [emptyEntry(at: now, districtID: district.id, districtName: district.displayName)]
        }

        let calendar = PrayerClock.calendar()
        let horizon = calendar.date(byAdding: .day, value: max(1, horizonDays), to: now)
            ?? now.addingTimeInterval(TimeInterval(max(1, horizonDays)) * 86_400)
        var eventDates = Set<Date>()

        for day in snapshot.days {
            for prayer in PrayerTimeID.allCases {
                guard let date = PrayerClock.date(isoDate: day.date, time: day.time(for: prayer)),
                      date > now, date <= horizon else { continue }
                eventDates.insert(date)
            }
        }

        // Midnight entries keep the six displayed times in sync when the local day changes.
        var nextMidnight = calendar.date(
            byAdding: .day,
            value: 1,
            to: calendar.startOfDay(for: now)
        )
        while let midnight = nextMidnight, midnight <= horizon {
            if midnight > now { eventDates.insert(midnight) }
            nextMidnight = calendar.date(byAdding: .day, value: 1, to: midnight)
        }

        let dates = [now] + eventDates.sorted()
        return dates.map { entryDate in
            let next = PrayerClock.nextPrayer(in: snapshot.days, after: entryDate)
            let localDate = PrayerClock.localDateString(entryDate)
            let displayDate = next.map { PrayerClock.localDateString($0.date) } ?? localDate
            return PrayerWidgetScheduleEntry(
                date: entryDate,
                districtID: district.id,
                districtName: district.displayName,
                day: snapshot.days.first(where: { $0.date == displayDate })
                    ?? snapshot.days.first(where: { $0.date == localDate }),
                nextPrayer: next?.prayer,
                nextPrayerDate: next?.date,
                isOffline: snapshot.isOffline
            )
        }
    }

    private static func emptyEntry(at date: Date, districtID: String, districtName: String) -> PrayerWidgetScheduleEntry {
        PrayerWidgetScheduleEntry(
            date: date,
            districtID: districtID,
            districtName: districtName,
            day: nil,
            nextPrayer: nil,
            nextPrayerDate: nil,
            isOffline: true
        )
    }
}
