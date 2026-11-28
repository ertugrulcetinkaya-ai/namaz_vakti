import XCTest
@testable import NamazVakti

final class AppActivationRefreshPolicyTests: XCTestCase {
    func testFreshOnlineSnapshotWithSevenDaysOfCoverageSkipsNetworkRefresh() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "12:00"))
        let snapshot = PrayerSnapshot(
            districtID: "9206",
            days: try days(starting: "2026-11-29", count: 7),
            fetchedAt: now.addingTimeInterval(-5 * 60 * 60),
            source: .combined,
            isOffline: false
        )

        XCTAssertFalse(AppActivationRefreshPolicy.shouldRefreshNetwork(snapshot: snapshot, now: now))
    }

    func testNetworkRefreshIsRequiredWhenSnapshotIsStaleOfflineOrShortOnCoverage() throws {
        let now = try XCTUnwrap(PrayerClock.date(isoDate: "2026-11-29", time: "12:00"))
        let sevenDays = try days(starting: "2026-11-29", count: 7)

        let stale = snapshot(days: sevenDays, fetchedAt: now.addingTimeInterval(-6 * 60 * 60), isOffline: false)
        let offline = snapshot(days: sevenDays, fetchedAt: now.addingTimeInterval(-60), isOffline: true)
        let short = snapshot(days: Array(sevenDays.prefix(6)), fetchedAt: now.addingTimeInterval(-60), isOffline: false)

        XCTAssertTrue(AppActivationRefreshPolicy.shouldRefreshNetwork(snapshot: stale, now: now))
        XCTAssertTrue(AppActivationRefreshPolicy.shouldRefreshNetwork(snapshot: offline, now: now))
        XCTAssertTrue(AppActivationRefreshPolicy.shouldRefreshNetwork(snapshot: short, now: now))
    }

    private func snapshot(days: [PrayerDay], fetchedAt: Date, isOffline: Bool) -> PrayerSnapshot {
        PrayerSnapshot(
            districtID: "9206",
            days: days,
            fetchedAt: fetchedAt,
            source: isOffline ? .cache : .diyanetMirror,
            isOffline: isOffline
        )
    }

    private func days(starting date: String, count: Int) throws -> [PrayerDay] {
        try (0..<count).map { offset in
            PrayerDay(
                date: try XCTUnwrap(PrayerClock.addDays(offset, to: date)),
                imsak: "05:45",
                sunrise: "07:15",
                dhuhr: "12:30",
                asr: "15:10",
                maghrib: "17:35",
                isha: "19:00"
            )
        }
    }
}
