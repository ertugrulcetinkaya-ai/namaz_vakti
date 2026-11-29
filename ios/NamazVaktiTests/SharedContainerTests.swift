import XCTest
@testable import NamazVakti

final class SharedContainerTests: XCTestCase {
    func testLegacySettingsAreCopiedOnlyOnce() throws {
        let suffix = UUID().uuidString
        let legacyName = "NamazVaktiLegacy-\(suffix)"
        let sharedName = "NamazVaktiShared-\(suffix)"
        let legacy = try XCTUnwrap(UserDefaults(suiteName: legacyName))
        let shared = try XCTUnwrap(UserDefaults(suiteName: sharedName))
        defer {
            UserDefaults.standard.removePersistentDomain(forName: legacyName)
            UserDefaults.standard.removePersistentDomain(forName: sharedName)
        }

        legacy.set("9206", forKey: "selectedDistrictID")
        legacy.set(["imsak", "isha"], forKey: "enabledPrayerNotifications")
        SharedContainer.migrateLegacySettingsIfNeeded(from: legacy, to: shared)

        XCTAssertEqual(shared.string(forKey: "selectedDistrictID"), "9206")
        XCTAssertEqual(shared.stringArray(forKey: "enabledPrayerNotifications"), ["imsak", "isha"])

        legacy.set("34001", forKey: "selectedDistrictID")
        SharedContainer.migrateLegacySettingsIfNeeded(from: legacy, to: shared)
        XCTAssertEqual(shared.string(forKey: "selectedDistrictID"), "9206")
    }
}
