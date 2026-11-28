import Foundation

public enum PrayerDataError: LocalizedError, Equatable {
    case invalidManifest
    case invalidResponse
    case invalidPrayerData
    case missingToday
    case sha256Mismatch
    case missingCoordinates
    case httpStatus(Int)
    case noCachedData

    public var errorDescription: String? {
        switch self {
        case .invalidManifest: "Vakit verisi manifesti geçersiz."
        case .invalidResponse: "Sunucudan geçersiz yanıt alındı."
        case .invalidPrayerData: "Namaz vakti verisi okunamadı."
        case .missingToday: "Bugünün namaz vakitleri yanıtta bulunamadı."
        case .sha256Mismatch: "Namaz vakti verisinin SHA-256 doğrulaması başarısız oldu."
        case .missingCoordinates: "Seçilen ilçe için koordinat bulunamadı."
        case .httpStatus(let status): "Sunucu isteği tamamlanamadı (HTTP \(status))."
        case .noCachedData: "Çevrimdışı kullanılabilecek kayıtlı vakit yok."
        }
    }
}

public struct PrayerHTTPClient: Sendable {
    private let session: URLSession

    public init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 15
        configuration.timeoutIntervalForResource = 15
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    func get(_ url: URL) async throws -> Data {
        var lastError: Error = PrayerDataError.invalidResponse
        for attempt in 0..<2 {
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "GET"
                request.timeoutInterval = 15
                request.setValue("NamazVakti iOS", forHTTPHeaderField: "User-Agent")
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else {
                    throw PrayerDataError.invalidResponse
                }
                guard (200..<300).contains(http.statusCode) else {
                    let statusError = PrayerDataError.httpStatus(http.statusCode)
                    if http.statusCode < 500 || attempt == 1 { throw statusError }
                    lastError = statusError
                    try await Task.sleep(for: .milliseconds(300))
                    continue
                }
                return data
            } catch {
                if attempt == 1 { throw error }
                lastError = error
                try await Task.sleep(for: .milliseconds(300))
            }
        }
        throw lastError
    }
}
