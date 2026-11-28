import Foundation

public struct DistrictCatalog: Sendable {
    public let provinces: [Province]
    public let districts: [District]

    public init(data: Data) throws {
        let decoded = try JSONDecoder().decode(CatalogData.self, from: data)
        guard decoded.provinces.count == 81, decoded.districts.count == 869,
              Set(decoded.districts.map(\.id)).count == decoded.districts.count else {
            throw CatalogError.invalidCatalog
        }
        provinces = decoded.provinces
        districts = decoded.districts
    }

    public init(bundle: Bundle = .main) throws {
        guard let url = bundle.url(forResource: "districts", withExtension: "json") else {
            throw CatalogError.missingResource
        }
        try self.init(data: Data(contentsOf: url))
    }

    public func districts(in provinceID: String) -> [District] {
        districts.filter { $0.provinceID == provinceID }.sorted { $0.name < $1.name }
    }

    public func search(_ query: String) -> [District] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return districts
        }
        return districts.filter {
            TurkishSearch.matches($0.name, query: query) ||
                TurkishSearch.matches($0.provinceName, query: query) ||
                TurkishSearch.matches($0.displayName, query: query)
        }
    }

    public func district(id: String?) -> District? {
        guard let id else { return nil }
        return districts.first { $0.id == id }
    }

    private struct CatalogData: Decodable {
        let provinces: [Province]
        let districts: [District]
    }

    public enum CatalogError: Error {
        case missingResource
        case invalidCatalog
    }
}
