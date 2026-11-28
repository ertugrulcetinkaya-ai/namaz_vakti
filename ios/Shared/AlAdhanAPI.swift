import Foundation

public enum AlAdhanParser {
    public static func parseCalendar(_ data: Data) throws -> [PrayerDay] {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let code = root["code"] as? Int, (200..<300).contains(code),
              (root["status"] as? String) == "OK",
              let rows = root["data"] as? [[String: Any]] else {
            throw PrayerDataError.invalidResponse
        }

        var days: [PrayerDay] = []
        var seen = Set<String>()
        for row in rows {
            guard let date = row["date"] as? [String: Any],
                  let gregorian = date["gregorian"] as? [String: Any],
                  let rawDate = gregorian["date"] as? String,
                  let isoDate = parseDate(rawDate),
                  let timings = row["timings"] as? [String: Any],
                  let imsak = PrayerTimeParser.validTime(timings["Fajr"] as? String),
                  let sunrise = PrayerTimeParser.validTime(timings["Sunrise"] as? String),
                  let dhuhr = PrayerTimeParser.validTime(timings["Dhuhr"] as? String),
                  let asr = PrayerTimeParser.validTime(timings["Asr"] as? String),
                  let maghrib = PrayerTimeParser.validTime(timings["Maghrib"] as? String),
                  let isha = PrayerTimeParser.validTime(timings["Isha"] as? String),
                  seen.insert(isoDate).inserted else {
                continue
            }
            days.append(
                PrayerDay(
                    date: isoDate,
                    imsak: imsak,
                    sunrise: sunrise,
                    dhuhr: dhuhr,
                    asr: asr,
                    maghrib: maghrib,
                    isha: isha,
                    hijriText: parseHijriText(date["hijri"] as? [String: Any])
                )
            )
        }
        days.sort { $0.date < $1.date }
        guard !days.isEmpty else { throw PrayerDataError.invalidPrayerData }
        return days
    }

    private static func parseDate(_ raw: String) -> String? {
        let components = raw.split(separator: "-").compactMap { Int($0) }
        guard components.count == 3 else { return nil }
        let iso = String(format: "%04d-%02d-%02d", components[2], components[1], components[0])
        guard let date = PrayerClock.localDate(iso), PrayerClock.localDateString(date) == iso else {
            return nil
        }
        return iso
    }

    private static func parseHijriText(_ hijri: [String: Any]?) -> String? {
        guard let hijri,
              let day = (hijri["day"] as? String) ?? (hijri["day"] as? Int).map(String.init),
              let year = (hijri["year"] as? String) ?? (hijri["year"] as? Int).map(String.init),
              let month = hijri["month"] as? [String: Any],
              let number = month["number"] as? Int,
              (1...12).contains(number) else {
            return nil
        }
        let names = [
            "Muharrem", "Safer", "Rebiülevvel", "Rebiülahir", "Cemaziyelevvel", "Cemaziyelahir",
            "Recep", "Şaban", "Ramazan", "Şevval", "Zilkade", "Zilhicce",
        ]
        return "\(day) \(names[number - 1]) \(year)"
    }
}

public struct AlAdhanClient: Sendable {
    private let http: PrayerHTTPClient
    private let baseURL: URL

    public init(
        http: PrayerHTTPClient = PrayerHTTPClient(),
        baseURL: URL = URL(string: "https://api.aladhan.com/v1/")!
    ) {
        self.http = http
        self.baseURL = baseURL
    }

    public func fetch(
        district: District,
        from startDate: String,
        through endDate: String
    ) async throws -> [PrayerDay] {
        let months = monthSequence(from: startDate, through: endDate)
        guard !months.isEmpty else { throw PrayerDataError.invalidPrayerData }
        var result: [PrayerDay] = []
        for (year, month) in months {
            let url = try calendarURL(district: district, year: year, month: month)
            result.append(contentsOf: try AlAdhanParser.parseCalendar(await http.get(url)))
        }
        var byDate: [String: PrayerDay] = [:]
        for day in result { byDate[day.date] = day }
        return byDate.values.sorted { $0.date < $1.date }
    }

    private func calendarURL(district: District, year: Int, month: Int) throws -> URL {
        guard var components = URLComponents(
            url: baseURL.appending(path: "calendar/\(year)/\(month)"),
            resolvingAgainstBaseURL: false
        ) else {
            throw PrayerDataError.invalidResponse
        }
        components.queryItems = [
            URLQueryItem(name: "latitude", value: String(district.latitude)),
            URLQueryItem(name: "longitude", value: String(district.longitude)),
            URLQueryItem(name: "method", value: "13"),
            URLQueryItem(name: "school", value: "0"),
            URLQueryItem(name: "calendarMethod", value: "HJCoSA"),
            URLQueryItem(name: "tune", value: "0,-1,-8,6,5,9,0,2,0"),
            URLQueryItem(name: "timezonestring", value: PrayerClock.timeZoneIdentifier),
        ]
        guard let url = components.url else { throw PrayerDataError.invalidResponse }
        return url
    }

    private func monthSequence(from start: String, through end: String) -> [(Int, Int)] {
        guard let startParts = Self.yearMonth(start), let endParts = Self.yearMonth(end) else { return [] }
        var year = startParts.0
        var month = startParts.1
        var months: [(Int, Int)] = []
        while year < endParts.0 || (year == endParts.0 && month <= endParts.1) {
            months.append((year, month))
            month += 1
            if month == 13 {
                month = 1
                year += 1
            }
        }
        return months
    }

    private static func yearMonth(_ isoDate: String) -> (Int, Int)? {
        let parts = isoDate.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]) else { return nil }
        return (parts[0], parts[1])
    }
}

private enum PrayerTimeParser {
    static func validTime(_ raw: String?) -> String? {
        guard let raw else { return nil }
        let value = raw.split(separator: " ").first.map(String.init) ?? raw
        guard value.range(of: "^[0-9]{2}:[0-9]{2}$", options: .regularExpression) != nil,
              PrayerClock.date(isoDate: "2026-01-01", time: value) != nil else {
            return nil
        }
        return value
    }
}
