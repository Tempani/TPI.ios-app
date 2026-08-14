import Foundation

/// Lightweight non-sensitive persistence (cart id, region, wishlist).
enum LocalStore {
    private static let defaults = UserDefaults.standard

    enum Key: String {
        case cartId = "tempani_cart_id"
        case regionId = "tempani_region_id"
        case wishlist = "tempani_wishlist"
    }

    static func string(_ key: Key) -> String? {
        defaults.string(forKey: key.rawValue)
    }

    static func set(_ value: String?, for key: Key) {
        if let value {
            defaults.set(value, forKey: key.rawValue)
        } else {
            defaults.removeObject(forKey: key.rawValue)
        }
    }

    static func stringArray(_ key: Key) -> [String] {
        defaults.stringArray(forKey: key.rawValue) ?? []
    }

    static func set(_ values: [String], for key: Key) {
        defaults.set(values, forKey: key.rawValue)
    }
}
