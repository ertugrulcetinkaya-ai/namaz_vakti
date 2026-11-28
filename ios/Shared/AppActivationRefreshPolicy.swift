import Foundation

public enum AppActivationRefreshPolicy {
    public static let freshnessWindow: TimeInterval = 6 * 60 * 60
    public static let minimumCoveredDays = 7

    /// Returns true when foreground activation should make a network request.
    public static func shouldRefreshNetwork(snapshot: PrayerSnapshot?, now: Date) -> Bool {
        guard let snapshot, !snapshot.isOffline else { return true }

        let age = now.timeIntervalSince(snapshot.fetchedAt)
        guard age >= 0, age < freshnessWindow else { return true }

        let today = PrayerClock.localDateString(now)
        let requiredDates = (0..<minimumCoveredDays).compactMap { PrayerClock.addDays($0, to: today) }
        guard requiredDates.count == minimumCoveredDays else { return true }
        let availableDates = Set(snapshot.days.map(\.date))
        return !requiredDates.allSatisfy(availableDates.contains)
    }
}
