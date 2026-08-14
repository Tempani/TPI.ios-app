import Foundation

struct RegionService {
    private let client: APIClient

    init(client: APIClient = .shared) {
        self.client = client
    }

    func listRegions() async throws -> [StoreRegion] {
        let response: RegionsResponse = try await client.request(
            method: "GET",
            path: "/store/regions",
            query: ["limit": "50"]
        )
        return response.regions
    }

    func ensureRegionId() async throws -> String {
        if let stored = LocalStore.string(.regionId), !stored.isEmpty {
            return stored
        }
        let regions = try await listRegions()
        guard let first = regions.first else {
            throw APIError.invalidConfiguration("No sales region is available.")
        }
        LocalStore.set(first.id, for: .regionId)
        return first.id
    }
}
