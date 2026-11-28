import CryptoKit
import Foundation

public struct DiyanetMirrorEntry: Codable, Sendable {
    public let path: String
    public let sha256: String
    public let firstDate: String
    public let lastDate: String
}

public struct DiyanetMirrorManifest: Codable, Sendable {
    public let schema: Int
    public let generatedAt: String?
    public let source: String
    public let files: [String: DiyanetMirrorEntry]

    public static func parse(_ data: Data) throws -> DiyanetMirrorManifest {
        guard let manifest = try? JSONDecoder().decode(DiyanetMirrorManifest.self, from: data),
              manifest.schema == 1,
              manifest.source == "namazvakti.mtopal.dev",
              !manifest.files.isEmpty else {
            throw PrayerDataError.invalidManifest
        }
        for (districtID, entry) in manifest.files {
            guard districtID.range(of: "^[0-9]+$", options: .regularExpression) != nil,
                  entry.sha256.range(of: "^[0-9a-fA-F]{64}$", options: .regularExpression) != nil,
                  PrayerClock.localDate(entry.firstDate) != nil,
                  PrayerClock.localDate(entry.lastDate) != nil,
                  entry.firstDate <= entry.lastDate,
                  entry.path == "\(entry.firstDate.prefix(4))/\(districtID).json" else {
                throw PrayerDataError.invalidManifest
            }
        }
        return manifest
    }
}

public enum DiyanetMirrorParser {
    public static func verifiedDays(
        from body: Data,
        entry: DiyanetMirrorEntry,
        today: String
    ) throws -> [PrayerDay] {
        let digest = SHA256.hash(data: body).map { String(format: "%02x", $0) }.joined()
        guard digest.caseInsensitiveCompare(entry.sha256) == .orderedSame else {
            throw PrayerDataError.sha256Mismatch
        }

        let days = try parseDays(body)
        guard days.first?.date == entry.firstDate,
              days.last?.date == entry.lastDate else {
            throw PrayerDataError.invalidPrayerData
        }
        guard days.contains(where: { $0.date == today }) else {
            throw PrayerDataError.missingToday
        }
        // The mirror may start with yesterday when its daily feed rolls over; today must still exist.
        return days
    }

    public static func parseDays(_ body: Data) throws -> [PrayerDay] {
        guard let rows = try? JSONSerialization.jsonObject(with: body) as? [Any] else {
            throw PrayerDataError.invalidResponse
        }
        var days: [PrayerDay] = []
        var seenDates = Set<String>()
        for element in rows {
            guard let row = element as? [String: Any],
                  let day = parseDay(row),
                  seenDates.insert(day.date).inserted else {
                continue
            }
            days.append(day)
        }
        days.sort { $0.date < $1.date }
        guard !days.isEmpty else { throw PrayerDataError.invalidPrayerData }
        return days
    }

    private static func parseDay(_ row: [String: Any]) -> PrayerDay? {
        guard let rawDate = row["MiladiTarihKisa"] as? String,
              let date = parseDiyanetDate(rawDate),
              let imsak = validTime(row["Imsak"] as? String),
              let sunrise = validTime(row["Gunes"] as? String),
              let dhuhr = validTime(row["Ogle"] as? String),
              let asr = validTime(row["Ikindi"] as? String),
              let maghrib = validTime(row["Aksam"] as? String),
              let isha = validTime(row["Yatsi"] as? String),
              let hijri = row["HicriTarihKisa"] as? String else {
            return nil
        }
        return PrayerDay(
            date: date,
            imsak: imsak,
            sunrise: sunrise,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha,
            hijriText: hijri.isEmpty ? nil : hijri
        )
    }

    static func parseDiyanetDate(_ value: String) -> String? {
        let components = value.split(separator: ".").compactMap { Int($0) }
        guard components.count == 3 else { return nil }
        let iso = String(format: "%04d-%02d-%02d", components[2], components[1], components[0])
        guard let parsed = PrayerClock.localDate(iso),
              PrayerClock.localDateString(parsed) == iso else {
            return nil
        }
        return iso
    }

    static func validTime(_ value: String?) -> String? {
        guard let value, value.range(of: "^[0-9]{2}:[0-9]{2}$", options: .regularExpression) != nil,
              PrayerClock.date(isoDate: "2026-01-01", time: value) != nil else {
            return nil
        }
        return value
    }
}

public struct DiyanetMirrorClient: Sendable {
    private let http: PrayerHTTPClient
    private let baseURL: URL

    public init(
        http: PrayerHTTPClient = PrayerHTTPClient(),
        baseURL: URL = URL(string: "https://raw.githubusercontent.com/ertugrulcetinkaya-ai/namaz_vakti/diyanet-data/v1/")!
    ) {
        self.http = http
        self.baseURL = baseURL
    }

    public func fetch(districtID: String, today: String) async throws -> [PrayerDay] {
        let manifestURL = baseURL.appending(path: "manifest.json")
        let manifest = try DiyanetMirrorManifest.parse(await http.get(manifestURL))
        guard let entry = manifest.files[districtID] else {
            throw PrayerDataError.invalidManifest
        }
        let body = try await http.get(baseURL.appending(path: entry.path))
        return try DiyanetMirrorParser.verifiedDays(from: body, entry: entry, today: today)
    }
}
