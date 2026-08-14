import Foundation
import Security

/// Secure storage for customer JWT sessions. Never store Mollie/Turso/admin secrets here.
final class KeychainStore: @unchecked Sendable {
    static let shared = KeychainStore()

    private let service = "com.tempani.ios"
    private let lock = NSLock()

    enum Key: String {
        case authToken = "tempani_auth_token"
    }

    func set(_ value: String?, for key: Key) {
        lock.lock()
        defer { lock.unlock() }
        deleteUnlocked(key)
        guard let value, let data = value.data(using: .utf8) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        SecItemAdd(query as CFDictionary, nil)
    }

    func string(for key: Key) -> String? {
        lock.lock()
        defer { lock.unlock() }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func delete(_ key: Key) {
        lock.lock()
        defer { lock.unlock() }
        deleteUnlocked(key)
    }

    private func deleteUnlocked(_ key: Key) {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: key.rawValue,
        ]
        SecItemDelete(query as CFDictionary)
    }
}
