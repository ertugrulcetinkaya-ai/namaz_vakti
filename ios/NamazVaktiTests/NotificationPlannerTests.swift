import XCTest
@testable import NamazVakti

final class NotificationPlannerTests: XCTestCase {
    func testPlanIsLimitedToSixtyIncludingRefreshReminder() throws {
        let days = try (0..<90).map { offset -> PrayerDay in
            let date = try XCTUnwrap(PrayerClock.addDays(offset, to: "2026-01-01"))
            return day(date)
        }
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-01-01", time: "00:01"))

        let planned = NotificationPlanner.plan(
            days: days,
            enabledPrayers: Set(PrayerTimeID.allCases),
            districtName: "Çankaya, ANKARA",
            now: now
        )

        XCTAssertEqual(planned.count, 60)
        XCTAssertEqual(planned.filter { $0.id.hasPrefix("vakit-guncelle-") }.count, 1)
        XCTAssertEqual(planned.filter { $0.id.hasPrefix("vakit-") && !$0.id.hasPrefix("vakit-guncelle-") }.count, 59)
    }

    func testDisabledAndPastPrayersAreSkipped() throws {
        let day = PrayerDay(
            date: "2026-11-29",
            imsak: "05:00",
            sunrise: "06:30",
            dhuhr: "12:00",
            asr: "15:00",
            maghrib: "17:00",
            isha: "19:00"
        )
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "12:30"))

        let planned = NotificationPlanner.plan(
            days: [day],
            enabledPrayers: [.imsak, .dhuhr, .isha],
            districtName: "Çankaya",
            now: now
        )

        XCTAssertEqual(planned.map(\.id), ["vakit-2026-11-29-yatsi", "vakit-guncelle-2026-11-29"])
        XCTAssertEqual(planned.first?.title, "Yatsı vakti")
        XCTAssertEqual(planned.first?.body, "Çankaya 19:00")
    }

    func testNoEnabledPrayerProducesNoNotifications() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "00:01"))
        XCTAssertTrue(NotificationPlanner.plan(
            days: [day("2026-11-29")],
            enabledPrayers: [],
            districtName: "Çankaya",
            now: now
        ).isEmpty)
    }

    private func day(_ date: String) -> PrayerDay {
        PrayerDay(
            date: date,
            imsak: "05:00",
            sunrise: "06:30",
            dhuhr: "12:00",
            asr: "15:00",
            maghrib: "17:00",
            isha: "19:00"
        )
    }
}
