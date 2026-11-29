import Combine
import Foundation
import WidgetKit

@MainActor
final class AppModel: ObservableObject {
    @Published private(set) var snapshot: PrayerSnapshot?
    @Published private(set) var isLoading = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var errorMessage: String?

    let settings: SettingsStore
    let catalog: DistrictCatalog?

    private let repository: PrayerRepository
    private let notifications: LocalNotificationManager
    private var didBootstrap = false

    init(
        settings: SettingsStore = SettingsStore(migrateLegacyValues: true),
        catalog: DistrictCatalog? = try? DistrictCatalog(),
        repository: PrayerRepository = PrayerRepository(cache: PrayerCacheStore(migrateLegacyCache: true)),
        notifications: LocalNotificationManager = .shared
    ) {
        self.settings = settings
        self.catalog = catalog
        self.repository = repository
        self.notifications = notifications
    }

    var selectedDistrict: District? {
        catalog?.district(id: settings.selectedDistrictID)
    }

    func bootstrap() async {
        guard !didBootstrap else { return }
        didBootstrap = true
        guard let district = selectedDistrict else { return }
        snapshot = await repository.cachedSnapshot(districtID: district.id)
        if let snapshot {
            await scheduleNotifications(for: snapshot, district: district)
        }
        await refresh()
    }

    func selectDistrict(_ district: District) async {
        settings.selectedDistrictID = district.id
        WidgetCenter.shared.reloadAllTimelines()
        snapshot = await repository.cachedSnapshot(districtID: district.id)
        errorMessage = nil
        await scheduleNotifications(for: nil, district: district)
        if let snapshot {
            await scheduleNotifications(for: snapshot, district: district)
        }
        await refresh()
    }

    func refresh() async {
        guard !isLoading, !isRefreshing, let district = selectedDistrict else { return }
        errorMessage = nil
        if snapshot == nil {
            isLoading = true
        } else {
            isRefreshing = true
        }
        defer {
            isLoading = false
            isRefreshing = false
        }

        do {
            let freshSnapshot = try await repository.refresh(district: district)
            snapshot = freshSnapshot
            await scheduleNotifications(for: freshSnapshot, district: district)
            WidgetCenter.shared.reloadAllTimelines()
        } catch {
            guard !Task.isCancelled else { return }
            if let cached = await repository.cachedSnapshot(districtID: district.id) {
                snapshot = cached
                await scheduleNotifications(for: cached, district: district)
            } else if let currentSnapshot = snapshot {
                snapshot = currentSnapshot.asOfflineCache()
                await scheduleNotifications(for: snapshot, district: district)
            } else {
                errorMessage = (error as? PrayerDataError)?.localizedDescription
                    ?? "Vakitler alınamadı. İnternet bağlantınızı kontrol edip tekrar deneyin."
            }
        }
        BackgroundPrayerRefresh.schedule()
    }

    func setNotificationEnabled(_ enabled: Bool, for prayer: PrayerTimeID) async {
        if enabled, !(await notifications.requestAuthorization()) {
            errorMessage = "Bildirim izni verilmedi. İzni Ayarlar’dan açabilirsiniz."
            return
        }
        settings.setNotificationEnabled(enabled, for: prayer)
        await scheduleNotifications(for: snapshot, district: selectedDistrict)
    }

    func appBecameActive(now: Date = Date()) async {
        if AppActivationRefreshPolicy.shouldRefreshNetwork(snapshot: snapshot, now: now) {
            await refresh()
        } else if let snapshot {
            await scheduleNotifications(for: snapshot, district: selectedDistrict)
        }
    }

    private func scheduleNotifications(for snapshot: PrayerSnapshot?, district: District?) async {
        await notifications.schedule(
            days: snapshot?.days ?? [],
            districtName: district?.displayName ?? "",
            enabledPrayers: settings.enabledPrayerNotifications
        )
    }
}
