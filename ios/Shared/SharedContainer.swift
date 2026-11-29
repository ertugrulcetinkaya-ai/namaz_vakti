import Foundation

public enum SharedContainer {
    public static let appGroupIdentifier = "group.io.github.ertugrulcetinkaya.namazvakti"

    private static let selectedDistrictKey = "selectedDistrictID"
    private static let enabledPrayerNotificationsKey = "enabledPrayerNotifications"
    private static let settingsMigrationKey = "didMigrateNamazVaktiSettingsToAppGroup"
    private static let cacheMigrationKey = "didMigrateNamazVaktiCacheToAppGroup"

    public static func userDefaults(fileManager: FileManager = .default) -> UserDefaults {
        guard fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) != nil,
              let shared = UserDefaults(suiteName: appGroupIdentifier) else {
            return .standard
        }
        return shared
    }

    public static func applicationSupportDirectory(fileManager: FileManager = .default) -> URL {
        let fallback = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        guard let container = fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) else {
            return fallback
        }
        return container.appendingPathComponent("Library/Application Support", isDirectory: true)
    }

    public static func migrateLegacySettingsIfNeeded(from legacy: UserDefaults, to shared: UserDefaults) {
        guard !shared.bool(forKey: settingsMigrationKey) else { return }

        if shared.object(forKey: selectedDistrictKey) == nil,
           let selectedDistrict = legacy.string(forKey: selectedDistrictKey) {
            shared.set(selectedDistrict, forKey: selectedDistrictKey)
        }
        if shared.object(forKey: enabledPrayerNotificationsKey) == nil,
           let enabledPrayers = legacy.stringArray(forKey: enabledPrayerNotificationsKey) {
            shared.set(enabledPrayers, forKey: enabledPrayerNotificationsKey)
        }
        shared.set(true, forKey: settingsMigrationKey)
    }

    public static func migrateLegacyPrayerCacheIfNeeded(
        to sharedDirectory: URL,
        fileManager: FileManager = .default
    ) {
        guard fileManager.containerURL(forSecurityApplicationGroupIdentifier: appGroupIdentifier) != nil,
              let sharedDefaults = UserDefaults(suiteName: appGroupIdentifier),
              !sharedDefaults.bool(forKey: cacheMigrationKey) else { return }
        let legacySupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? fileManager.temporaryDirectory
        let legacyDirectory = legacySupport.appendingPathComponent("PrayerCalendars", isDirectory: true)
        guard legacyDirectory.standardizedFileURL != sharedDirectory.standardizedFileURL else {
            sharedDefaults.set(true, forKey: cacheMigrationKey)
            return
        }

        do {
            try fileManager.createDirectory(at: sharedDirectory, withIntermediateDirectories: true)
            if fileManager.fileExists(atPath: legacyDirectory.path) {
                let oldFiles = try fileManager.contentsOfDirectory(
                    at: legacyDirectory,
                    includingPropertiesForKeys: nil,
                    options: [.skipsHiddenFiles]
                )
                for oldFile in oldFiles where oldFile.pathExtension == "json" {
                    let destination = sharedDirectory.appendingPathComponent(oldFile.lastPathComponent)
                    guard !fileManager.fileExists(atPath: destination.path) else { continue }
                    try fileManager.copyItem(at: oldFile, to: destination)
                }
            }
            sharedDefaults.set(true, forKey: cacheMigrationKey)
        } catch {
            // Keep the migration eligible for a later launch if any copy fails.
        }
    }
}
