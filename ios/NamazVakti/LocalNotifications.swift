import BackgroundTasks
import Foundation
import UserNotifications

@MainActor
final class LocalNotificationManager {
    static let shared = LocalNotificationManager()

    func requestAuthorization() async -> Bool {
        do {
            return try await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            return false
        }
    }

    func schedule(
        days: [PrayerDay],
        districtName: String,
        enabledPrayers: Set<PrayerTimeID>,
        now: Date = Date()
    ) async {
        let center = UNUserNotificationCenter.current()
        let planned = NotificationPlanner.plan(
            days: days,
            enabledPrayers: enabledPrayers,
            districtName: districtName,
            now: now
        )
        let pending = await center.pendingNotificationRequests()
        let oldIDs = pending.map(\.identifier).filter { $0.hasPrefix("vakit-") }
        center.removePendingNotificationRequests(withIdentifiers: oldIDs)

        for plan in planned {
            let content = UNMutableNotificationContent()
            content.title = plan.title
            content.body = plan.body
            content.sound = .default

            var components = PrayerClock.calendar().dateComponents(
                in: TimeZone(identifier: PrayerClock.timeZoneIdentifier)!,
                from: plan.fireDate
            )
            components.timeZone = TimeZone(identifier: PrayerClock.timeZoneIdentifier)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            let request = UNNotificationRequest(identifier: plan.id, content: content, trigger: trigger)
            try? await center.add(request)
        }
    }
}

@MainActor
enum BackgroundPrayerRefresh {
    static let identifier = "io.github.ertugrulcetinkaya.namazvakti.refresh"

    static func register(model: AppModel) {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: identifier, using: nil) { [weak model] task in
            guard let refreshTask = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            Task { @MainActor [weak model] in
                guard let model else {
                    refreshTask.setTaskCompleted(success: false)
                    return
                }
                await model.refresh()
                refreshTask.setTaskCompleted(success: model.snapshot?.isOffline == false)
                schedule()
            }
        }
    }

    static func schedule() {
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: identifier)
        let request = BGAppRefreshTaskRequest(identifier: identifier)
        request.earliestBeginDate = Date(timeIntervalSinceNow: 12 * 60 * 60)
        try? BGTaskScheduler.shared.submit(request)
    }
}
