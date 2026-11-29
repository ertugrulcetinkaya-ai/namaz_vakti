import Combine
import Foundation

@MainActor
public final class SettingsStore: ObservableObject {
    private let defaults: UserDefaults
    private let districtKey = "selectedDistrictID"
    private let notificationsKey = "enabledPrayerNotifications"

    @Published public var selectedDistrictID: String? {
        didSet {
            if let selectedDistrictID {
                defaults.set(selectedDistrictID, forKey: districtKey)
            } else {
                defaults.removeObject(forKey: districtKey)
            }
        }
    }

    @Published private var notificationKeys: Set<String> {
        didSet { defaults.set(notificationKeys.sorted(), forKey: notificationsKey) }
    }

    public var enabledPrayerNotifications: Set<PrayerTimeID> {
        Set(notificationKeys.compactMap(PrayerTimeID.init(rawValue:)))
    }

    public init(defaults: UserDefaults? = nil, migrateLegacyValues: Bool = false) {
        let storage = defaults ?? SharedContainer.userDefaults()
        if migrateLegacyValues {
            SharedContainer.migrateLegacySettingsIfNeeded(from: .standard, to: storage)
        }
        self.defaults = storage
        selectedDistrictID = storage.string(forKey: districtKey)
        notificationKeys = Set(storage.stringArray(forKey: notificationsKey) ?? [])
    }

    public func isNotificationEnabled(for prayer: PrayerTimeID) -> Bool {
        notificationKeys.contains(prayer.rawValue)
    }

    public func setNotificationEnabled(_ enabled: Bool, for prayer: PrayerTimeID) {
        if enabled {
            notificationKeys.insert(prayer.rawValue)
        } else {
            notificationKeys.remove(prayer.rawValue)
        }
    }
}
