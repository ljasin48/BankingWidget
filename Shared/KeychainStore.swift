import Foundation
import Security

enum KeychainStore {
    private static let service = "com.loganjasin.RobinhoodBanking"
    private static let accessGroup = "HZMFVJ4B45.com.loganjasin.RobinhoodBanking"
    static let snapshotURLAccount = "snapshotURL"
    static let grokBuildKeyAccount = "grokBuildAPIKey"
    static let bankingReadAccount = "bankingRead"
    private static let legacyReadKeyAccount = "readAPIKey"

    static func save(account: String, value: String) throws {
        let data = Data(value.utf8)
        delete(account: account)
        var add = sharedQuery(account: account)
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(add as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw KeychainError.unhandled(status)
        }
    }

    static func read(account: String) -> String? {
        if let value = read(account: account, query: sharedQuery(account: account)) {
            return value
        }
        // Older installs saved the URL and key before the widget shared this Keychain group.
        guard let legacy = read(account: account, query: legacyQuery(account: account)) else {
            return nil
        }
        try? save(account: account, value: legacy)
        return legacy
    }

    static func delete(account: String) {
        SecItemDelete(sharedQuery(account: account) as CFDictionary)
        SecItemDelete(legacyQuery(account: account) as CFDictionary)
    }

    static func migrateToSharedAccessGroup() {
        for account in [snapshotURLAccount, grokBuildKeyAccount, bankingReadAccount, legacyReadKeyAccount] {
            _ = read(account: account)
        }
        if bankingRead == nil, let legacy = read(account: legacyReadKeyAccount) {
            try? save(account: bankingReadAccount, value: legacy)
        }
    }

    private static func sharedQuery(account: String) -> [String: Any] {
        var query = legacyQuery(account: account)
        query[kSecAttrAccessGroup as String] = accessGroup
        return query
    }

    private static func legacyQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    private static func read(account: String, query: [String: Any]) -> String? {
        var lookup = query
        lookup[kSecReturnData as String] = true
        lookup[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(lookup as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    static var snapshotURL: String? { read(account: snapshotURLAccount) }
    static var grokBuildAPIKey: String? { read(account: grokBuildKeyAccount) }
    static var bankingRead: String? {
        if let value = read(account: bankingReadAccount) {
            return value
        }
        return read(account: legacyReadKeyAccount)
    }

    static var isConfigured: Bool {
        [snapshotURL, grokBuildAPIKey, bankingRead].allSatisfy { value in
            guard let value else { return false }
            return !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
}

enum KeychainError: Error {
    case unhandled(OSStatus)
}
