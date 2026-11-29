import XCTest
@testable import NamazVakti

final class PrayerWidgetTimelineTests: XCTestCase {
    func testTimelineIncludesPrayerTransitionsAndMidnightForTwoDays() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "11:00"))
        let district = District(
            provinceID: "06",
            provinceName: "Ankara",
            id: "9206",
            name: "Çankaya",
            latitude: 39.9,
            longitude: 32.8
        )
        let days = [
            day("2026-11-29", imsak: "05:30", sunrise: "06:55", dhuhr: "12:10", asr: "15:00", maghrib: "17:35", isha: "18:55"),
            day("2026-11-30", imsak: "05:31", sunrise: "06:56", dhuhr: "12:10", asr: "15:00", maghrib: "17:34", isha: "18:54"),
            day("2026-12-01", imsak: "05:32", sunrise: "06:57", dhuhr: "12:10", asr: "15:00", maghrib: "17:34", isha: "18:54"),
        ]
        let snapshot = PrayerSnapshot(
            districtID: district.id,
            days: days,
            fetchedAt: now,
            source: .alAdhan,
            isOffline: false
        )

        let entries = PrayerWidgetTimelineBuilder.makeEntries(
            snapshot: snapshot,
            district: district,
            now: now
        )

        let entryDates = Set(entries.map(\.date))
        let firstDhuhr = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "12:10"))
        let firstAsr = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "15:00"))
        let midnight = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-30", time: "00:00"))
        let secondFajr = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-30", time: "05:31"))

        XCTAssertTrue(entryDates.contains(firstDhuhr))
        XCTAssertTrue(entryDates.contains(firstAsr))
        XCTAssertTrue(entryDates.contains(midnight))
        XCTAssertTrue(entryDates.contains(secondFajr))
        XCTAssertEqual(entries.first?.date, now)
        XCTAssertTrue(entries.allSatisfy { $0.date <= now.addingTimeInterval(2 * 86_400) })
    }

    func testEntryAtPrayerTransitionSelectsFollowingPrayerAndMidnightDay() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "11:00"))
        let transition = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "12:10"))
        let midnight = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-30", time: "00:00"))
        let district = District(
            provinceID: "06",
            provinceName: "Ankara",
            id: "9206",
            name: "Çankaya",
            latitude: 39.9,
            longitude: 32.8
        )
        let snapshot = PrayerSnapshot(
            districtID: district.id,
            days: [
                day("2026-11-29", imsak: "05:30", sunrise: "06:55", dhuhr: "12:10", asr: "15:00", maghrib: "17:35", isha: "18:55"),
                day("2026-11-30", imsak: "05:31", sunrise: "06:56", dhuhr: "12:10", asr: "15:00", maghrib: "17:34", isha: "18:54"),
            ],
            fetchedAt: now,
            source: .alAdhan,
            isOffline: false
        )

        let entries = PrayerWidgetTimelineBuilder.makeEntries(snapshot: snapshot, district: district, now: now)
        let afterDhuhr = try XCTUnwrap(entries.first { $0.date == transition })
        let afterMidnight = try XCTUnwrap(entries.first { $0.date == midnight })

        XCTAssertEqual(afterDhuhr.nextPrayer, .asr)
        XCTAssertEqual(afterMidnight.day?.date, "2026-11-30")
        XCTAssertEqual(afterMidnight.nextPrayer, .imsak)
    }

    private func day(
        _ date: String,
        imsak: String,
        sunrise: String,
        dhuhr: String,
        asr: String,
        maghrib: String,
        isha: String
    ) -> PrayerDay {
        PrayerDay(
            date: date,
            imsak: imsak,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha
        )
    }
}
