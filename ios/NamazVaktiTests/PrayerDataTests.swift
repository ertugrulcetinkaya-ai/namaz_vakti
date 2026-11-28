import CryptoKit
import Foundation
import XCTest
@testable import NamazVakti

final class PrayerDataTests: XCTestCase {
    func testManifestParsesAndChecksTheDistrictEntry() throws {
        let manifest = try DiyanetMirrorManifest.parse(manifestData(
            entry: DiyanetMirrorEntry(
                path: "2026/9206.json",
                sha256: String(repeating: "a", count: 64),
                firstDate: "2026-11-28",
                lastDate: "2026-11-29"
            )
        ))

        XCTAssertEqual(manifest.schema, 1)
        XCTAssertEqual(manifest.files["9206"]?.firstDate, "2026-11-28")
    }

    func testMirrorRejectsASha256Mismatch() throws {
        let body = mirrorBody(dates: ["28.11.2026", "29.11.2026"])
        let entry = DiyanetMirrorEntry(
            path: "2026/9206.json",
            sha256: String(repeating: "0", count: 64),
            firstDate: "2026-11-28",
            lastDate: "2026-11-29"
        )

        XCTAssertThrowsError(try DiyanetMirrorParser.verifiedDays(
            from: body,
            entry: entry,
            today: "2026-11-29"
        )) { error in
            XCTAssertEqual(error as? PrayerDataError, .sha256Mismatch)
        }
    }

    func testMirrorAcceptsYesterdayAsFirstDayWhenTodayIsIncluded() throws {
        let body = mirrorBody(dates: ["28.11.2026", "29.11.2026"])
        let entry = DiyanetMirrorEntry(
            path: "2026/9206.json",
            sha256: sha256(body),
            firstDate: "2026-11-28",
            lastDate: "2026-11-29"
        )

        let days = try DiyanetMirrorParser.verifiedDays(
            from: body,
            entry: entry,
            today: "2026-11-29"
        )

        XCTAssertEqual(days.map(\.date), ["2026-11-28", "2026-11-29"])
    }

    func testCacheSnapshotIsNotMarkedAsNetworkUpdated() {
        let snapshot = PrayerSnapshot(
            districtID: "9206",
            days: [day("2026-11-29")],
            fetchedAt: Date(timeIntervalSince1970: 100),
            source: .diyanetMirror,
            isOffline: false
        ).asOfflineCache()

        XCTAssertEqual(snapshot.source, .cache)
        XCTAssertTrue(snapshot.isOffline)
        XCTAssertFalse(snapshot.wasUpdatedFromNetwork)
    }

    func testTurkishSearchIgnoresDiacriticsAndDottedI() {
        XCTAssertTrue(TurkishSearch.matches("KADIKÖY", query: "kadikoy"))
        XCTAssertTrue(TurkishSearch.matches("İSTANBUL", query: "istanbul"))
    }

    private func manifestData(entry: DiyanetMirrorEntry) -> Data {
        let object: [String: Any] = [
            "schema": 1,
            "source": "namazvakti.mtopal.dev",
            "files": ["9206": [
                "path": entry.path,
                "sha256": entry.sha256,
                "firstDate": entry.firstDate,
                "lastDate": entry.lastDate,
            ]],
        ]
        return try! JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])
    }

    private func mirrorBody(dates: [String]) -> Data {
        let rows: [[String: String]] = dates.map { date in
            [
                "MiladiTarihKisa": date,
                "HicriTarihKisa": "8 Cemaziyelahir 1448",
                "Imsak": "05:45",
                "Gunes": "07:15",
                "Ogle": "12:30",
                "Ikindi": "15:10",
                "Aksam": "17:35",
                "Yatsi": "19:00",
            ]
        }
        return try! JSONSerialization.data(withJSONObject: rows, options: [.sortedKeys])
    }

    private func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func day(_ date: String) -> PrayerDay {
        PrayerDay(
            date: date,
            imsak: "05:45",
            sunrise: "07:15",
            dhuhr: "12:30",
            asr: "15:10",
            maghrib: "17:35",
            isha: "19:00"
        )
    }
}
