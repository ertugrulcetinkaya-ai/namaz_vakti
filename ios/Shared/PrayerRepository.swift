import Foundation

public actor PrayerRepository {
    private let mirror: DiyanetMirrorClient
    private let alAdhan: AlAdhanClient
    private let cache: PrayerCacheStore

    public init(
        mirror: DiyanetMirrorClient = DiyanetMirrorClient(),
        alAdhan: AlAdhanClient = AlAdhanClient(),
        cache: PrayerCacheStore = PrayerCacheStore()
    ) {
        self.mirror = mirror
        self.alAdhan = alAdhan
        self.cache = cache
    }

    public func cachedSnapshot(districtID: String) async -> PrayerSnapshot? {
        guard let cached = await cache.read(districtID: districtID) else { return nil }
        return PrayerSnapshot(
            districtID: cached.districtID,
            days: cached.days,
            fetchedAt: cached.fetchedAt,
            source: .cache,
            isOffline: true
        )
    }

    public func refresh(district: District, now: Date = Date()) async throws -> PrayerSnapshot {
        let today = PrayerClock.localDateString(now)
        guard let throughDate = PrayerClock.addDays(60, to: today) else {
            throw PrayerDataError.invalidPrayerData
        }

        var mirrorDays: [PrayerDay]?
        do {
            mirrorDays = try await mirror.fetch(districtID: district.id, today: today)
        } catch {
            mirrorDays = nil
        }

        var alAdhanDays: [PrayerDay] = []
        let mirrorCoversWindow = mirrorDays?.last.map { $0.date >= throughDate } ?? false
        if !mirrorCoversWindow {
            do {
                alAdhanDays = try await alAdhan.fetch(
                    district: district,
                    from: today,
                    through: throughDate
                )
            } catch {
                guard let mirrorDays, mirrorDays.contains(where: { $0.date == today }) else {
                    throw error
                }
            }
        }

        var mergedByDate = Dictionary(uniqueKeysWithValues: alAdhanDays.map { ($0.date, $0) })
        for day in mirrorDays ?? [] { mergedByDate[day.date] = day }
        let days = mergedByDate.values.sorted { $0.date < $1.date }
        guard days.contains(where: { $0.date == today }) else {
            throw PrayerDataError.missingToday
        }

        let source: PrayerDataSource
        switch (mirrorDays != nil, !alAdhanDays.isEmpty) {
        case (true, true): source = .combined
        case (true, false): source = .diyanetMirror
        case (false, true): source = .alAdhan
        case (false, false): throw PrayerDataError.missingToday
        }

        let snapshot = PrayerSnapshot(
            districtID: district.id,
            days: days,
            fetchedAt: now,
            source: source,
            isOffline: false
        )
        await cache.write(snapshot)
        return snapshot
    }
}

public actor PrayerCacheStore {
    private let directory: URL
    private let fileManager: FileManager

    public init(
        directory: URL? = nil,
        fileManager: FileManager = .default,
        migrateLegacyCache: Bool = false
    ) {
        self.fileManager = fileManager
        if let directory {
            self.directory = directory
        } else {
            let support = SharedContainer.applicationSupportDirectory(fileManager: fileManager)
            self.directory = support.appendingPathComponent("PrayerCalendars", isDirectory: true)
            if migrateLegacyCache {
                SharedContainer.migrateLegacyPrayerCacheIfNeeded(to: self.directory, fileManager: fileManager)
            }
        }
    }

    public func read(districtID: String) -> CachedPrayerCalendar? {
        guard let url = fileURL(for: districtID),
              let data = try? Data(contentsOf: url),
              let cached = try? Self.decoder.decode(CachedPrayerCalendar.self, from: data),
              cached.districtID == districtID else {
            return nil
        }
        return cached
    }

    public func write(_ snapshot: PrayerSnapshot) {
        guard let url = fileURL(for: snapshot.districtID) else { return }
        do {
            try fileManager.createDirectory(
                at: directory,
                withIntermediateDirectories: true,
                attributes: nil
            )
            let cached = CachedPrayerCalendar(
                districtID: snapshot.districtID,
                days: snapshot.days,
                fetchedAt: snapshot.fetchedAt,
                source: snapshot.source
            )
            try Self.encoder.encode(cached).write(to: url, options: .atomic)
        } catch {
            // The live response is still usable when local storage is unavailable.
        }
    }

    private func fileURL(for districtID: String) -> URL? {
        guard districtID.range(of: "^[0-9]+$", options: .regularExpression) != nil else { return nil }
        return directory.appendingPathComponent("\(districtID).json", isDirectory: false)
    }

    private static var encoder: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private static var decoder: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}

public struct CachedPrayerCalendar: Codable, Sendable {
    public let districtID: String
    public let days: [PrayerDay]
    public let fetchedAt: Date
    public let source: PrayerDataSource
}
