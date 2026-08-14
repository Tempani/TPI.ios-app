import Foundation

/// In-memory TTL cache for catalogue / categories only.
/// Never used for live pricing, inventory, cart, checkout, payment, or orders.
actor CatalogueCache {
    static let shared = CatalogueCache()

    private struct Entry {
        let data: Data
        let expiry: Date
    }

    private var storage: [String: Entry] = [:]
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    func get<T: Decodable>(_ key: String) -> T? {
        guard let entry = storage[key], entry.expiry > Date() else {
            storage[key] = nil
            return nil
        }
        return try? decoder.decode(T.self, from: entry.data)
    }

    func set<T: Encodable>(_ value: T, for key: String, ttl: TimeInterval = AppConfig.catalogueCacheTTL) {
        guard let data = try? encoder.encode(value) else { return }
        storage[key] = Entry(data: data, expiry: Date().addingTimeInterval(ttl))
    }

    func removeAll() {
        storage.removeAll()
    }
}
