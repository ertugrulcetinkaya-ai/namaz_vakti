import Foundation

public struct Province: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }
}

public struct District: Codable, Hashable, Identifiable, Sendable {
    public let provinceID: String
    public let provinceName: String
    public let id: String
    public let name: String
    public let latitude: Double
    public let longitude: Double

    public var displayName: String {
        name == provinceName ? provinceName : "\(name), \(provinceName)"
    }

    public init(
        provinceID: String,
        provinceName: String,
        id: String,
        name: String,
        latitude: Double,
        longitude: Double
    ) {
        self.provinceID = provinceID
        self.provinceName = provinceName
        self.id = id
        self.name = name
        self.latitude = latitude
        self.longitude = longitude
    }
}

public enum PrayerTimeID: String, CaseIterable, Codable, Hashable, Identifiable, Sendable {
    case imsak
    case sunrise
    case dhuhr
    case asr
    case maghrib
    case isha

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .imsak: "İmsak"
        case .sunrise: "Güneş"
        case .dhuhr: "Öğle"
        case .asr: "İkindi"
        case .maghrib: "Akşam"
        case .isha: "Yatsı"
        }
    }

    public var notificationKey: String {
        switch self {
        case .imsak: "imsak"
        case .sunrise: "gunes"
        case .dhuhr: "ogle"
        case .asr: "ikindi"
        case .maghrib: "aksam"
        case .isha: "yatsi"
        }
    }
}

public struct PrayerDay: Codable, Hashable, Identifiable, Sendable {
    /// ISO calendar date (yyyy-MM-dd), interpreted in Europe/Istanbul.
    public let date: String
    public let imsak: String
    public let sunrise: String
    public let dhuhr: String
    public let asr: String
    public let maghrib: String
    public let isha: String
    public let hijriText: String?

    public var id: String { date }

    public init(
        date: String,
        imsak: String,
        sunrise: String,
        dhuhr: String,
        asr: String,
        maghrib: String,
        isha: String,
        hijriText: String? = nil
    ) {
        self.date = date
        self.imsak = imsak
        self.sunrise = sunrise
        self.dhuhr = dhuhr
        self.asr = asr
        self.maghrib = maghrib
        self.isha = isha
        self.hijriText = hijriText
    }

    public func time(for prayer: PrayerTimeID) -> String {
        switch prayer {
        case .imsak: imsak
        case .sunrise: sunrise
        case .dhuhr: dhuhr
        case .asr: asr
        case .maghrib: maghrib
        case .isha: isha
        }
    }
}

public enum PrayerDataSource: String, Codable, Sendable {
    case diyanetMirror
    case alAdhan
    case combined
    case cache
}

public struct PrayerSnapshot: Sendable {
    public let districtID: String
    public let days: [PrayerDay]
    public let fetchedAt: Date
    public let source: PrayerDataSource
    public let isOffline: Bool

    public var wasUpdatedFromNetwork: Bool { source != .cache }

    public init(
        districtID: String,
        days: [PrayerDay],
        fetchedAt: Date,
        source: PrayerDataSource,
        isOffline: Bool
    ) {
        self.districtID = districtID
        self.days = days
        self.fetchedAt = fetchedAt
        self.source = source
        self.isOffline = isOffline
    }

    public func asOfflineCache() -> PrayerSnapshot {
        PrayerSnapshot(
            districtID: districtID,
            days: days,
            fetchedAt: fetchedAt,
            source: .cache,
            isOffline: true
        )
    }
}

public enum PrayerClock {
    public static let timeZoneIdentifier = "Europe/Istanbul"

    public static func calendar() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: timeZoneIdentifier) ?? .current
        return calendar
    }

    public static func localDateString(_ date: Date) -> String {
        formatter("yyyy-MM-dd").string(from: date)
    }

    public static func localDate(_ value: String) -> Date? {
        let parts = value.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else {
            return nil
        }
        let year = parts[0]
        let month = parts[1]
        let date = parts[2]
        var components = DateComponents()
        components.timeZone = TimeZone(identifier: timeZoneIdentifier)
        components.year = year
        components.month = month
        components.day = date
        components.hour = 12
        guard let parsed = calendar().date(from: components) else { return nil }
        let check = calendar().dateComponents([.year, .month, .day], from: parsed)
        guard check.year == year, check.month == month, check.day == date else { return nil }
        return parsed
    }

    public static func addDays(_ amount: Int, to isoDate: String) -> String? {
        guard let date = localDate(isoDate),
              let next = calendar().date(byAdding: .day, value: amount, to: date) else {
            return nil
        }
        return localDateString(next)
    }

    public static func date(isoDate: String, time: String) -> Date? {
        let dateParts = isoDate.split(separator: "-").compactMap { Int($0) }
        let timeParts = time.split(separator: ":").compactMap { Int($0) }
        guard dateParts.count == 3, timeParts.count == 2,
              (1...12).contains(dateParts[1]), (0...23).contains(timeParts[0]),
              (0...59).contains(timeParts[1]) else {
            return nil
        }
        var components = DateComponents()
        components.timeZone = TimeZone(identifier: timeZoneIdentifier)
        components.year = dateParts[0]
        components.month = dateParts[1]
        components.day = dateParts[2]
        components.hour = timeParts[0]
        components.minute = timeParts[1]
        guard let parsed = calendar().date(from: components) else { return nil }
        let check = calendar().dateComponents([.year, .month, .day, .hour, .minute], from: parsed)
        guard check.year == dateParts[0], check.month == dateParts[1], check.day == dateParts[2],
              check.hour == timeParts[0], check.minute == timeParts[1] else {
            return nil
        }
        return parsed
    }

    public static func nextPrayer(in days: [PrayerDay], after now: Date) -> (prayer: PrayerTimeID, date: Date)? {
        for day in days.sorted(by: { $0.date < $1.date }) {
            for prayer in PrayerTimeID.allCases {
                guard let date = date(isoDate: day.date, time: day.time(for: prayer)), date > now else {
                    continue
                }
                return (prayer, date)
            }
        }
        return nil
    }

    public static func countdown(to date: Date, from now: Date) -> String {
        let totalSeconds = max(0, Int(date.timeIntervalSince(now)))
        let hours = totalSeconds / 3_600
        let minutes = (totalSeconds % 3_600) / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
    }

    public static func displayGregorianDate(_ date: Date) -> String {
        let display = formatter("EEEE, d MMMM yyyy", locale: Locale(identifier: "tr_TR"))
        return display.string(from: date)
    }

    public static func displayLastUpdated(_ date: Date) -> String {
        let display = formatter("d MMM yyyy, HH:mm", locale: Locale(identifier: "tr_TR"))
        return display.string(from: date)
    }

    public static func displayTime(_ date: Date) -> String {
        formatter("HH:mm", locale: Locale(identifier: "tr_TR")).string(from: date)
    }

    private static func formatter(_ format: String, locale: Locale = Locale(identifier: "en_US_POSIX")) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.calendar = calendar()
        formatter.timeZone = TimeZone(identifier: timeZoneIdentifier)
        formatter.dateFormat = format
        return formatter
    }
}

public enum TurkishSearch {
    public static func normalize(_ value: String) -> String {
        let locale = Locale(identifier: "tr_TR")
        let lowered = value.lowercased(with: locale).replacingOccurrences(of: "ı", with: "i")
        let decomposed = lowered.decomposedStringWithCanonicalMapping
        let scalars = decomposed.unicodeScalars.filter {
            !CharacterSet.nonBaseCharacters.contains($0)
        }
        return String(String.UnicodeScalarView(scalars))
    }

    public static func matches(_ candidate: String, query: String) -> Bool {
        let normalizedQuery = normalize(query).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalizedQuery.isEmpty else { return true }
        return normalize(candidate).contains(normalizedQuery)
    }
}
