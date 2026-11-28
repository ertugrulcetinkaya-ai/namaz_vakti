import XCTest
@testable import NamazVakti

final class PrayerClockTests: XCTestCase {
    func testAtMidnightNextPrayerIsTodayImsak() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "00:10"))
        let today = day("2026-11-29", imsak: "05:10")

        let next = PrayerClock.nextPrayer(in: [today], after: now)

        XCTAssertEqual(next?.prayer, .imsak)
        XCTAssertEqual(PrayerClock.countdown(to: try XCTUnwrap(next?.date), from: now), "05:00:00")
    }

    func testAfterYatsiNextPrayerIsTheFollowingDayImsak() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "23:00"))
        let today = day("2026-11-29", imsak: "05:10", isha: "19:00")
        let tomorrow = day("2026-11-30", imsak: "05:11", isha: "19:01")

        let next = PrayerClock.nextPrayer(in: [today, tomorrow], after: now)

        XCTAssertEqual(next?.prayer, .imsak)
        XCTAssertEqual(PrayerClock.localDateString(try XCTUnwrap(next?.date)), "2026-11-30")
    }

    private func day(_ date: String, imsak: String, isha: String = "19:00") -> PrayerDay {
        PrayerDay(
            date: date,
            imsak: imsak,
            sunrise: "07:15",
            dhuhr: "12:30",
            asr: "15:10",
            maghrib: "17:35",
            isha: isha
        )
    }
}
