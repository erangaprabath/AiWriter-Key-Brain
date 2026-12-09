//
//  OwnKeyStore.swift
//  AiWriter — Core/Data/Settings
//
//  Where the user's own API key lives: the iOS Keychain, never UserDefaults
//  and never our server. The item sits in the App Group's keychain access
//  group so the keyboard extension can read the key the app saved (the
//  keyboard needs Full Access for that, as it does for every AI tool).
//  "ThisDeviceOnly" keeps the key out of backups and iCloud Keychain.
//

import Foundation
import Security

protocol OwnKeyStoring: Sendable {
    /// The saved key, or nil when there isn't one.
    func savedKey(for provider: AIProvider) throws -> SavedOwnKey?
    /// Saves `key`, replacing any earlier one.
    func save(_ key: String, for provider: AIProvider) throws
    func remove(for provider: AIProvider) throws
}

struct KeychainOwnKeyStore: OwnKeyStoring {

    private static let service = "com.BigDream.keyBrain.own-ai-key"

    private func query(for provider: AIProvider) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Self.service,
            kSecAttrAccount as String: provider.rawValue
        ]
        #if !os(macOS)
        // The Mac app has no extension to share the key with: its key stays in
        // the login keychain, readable by Key Brain for Mac only.
        query[kSecAttrAccessGroup as String] = AppGroup.identifier
        #endif
        return query
    }

    func savedKey(for provider: AIProvider) throws -> SavedOwnKey? {
        var query = query(for: provider)
        query[kSecReturnData as String] = true
        query[kSecReturnAttributes as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw OwnKeyError.storage(status: status) }

        guard let found = item as? [String: Any],
              let data = found[kSecValueData as String] as? Data,
              let key = String(data: data, encoding: .utf8), !key.isEmpty else { return nil }
        return SavedOwnKey(provider: provider, key: key,
                           savedAt: found[kSecAttrModificationDate as String] as? Date)
    }

    func save(_ key: String, for provider: AIProvider) throws {
        try remove(for: provider)
        var item = query(for: provider)
        item[kSecValueData as String] = Data(key.utf8)
        #if !os(macOS)
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        #endif
        let status = SecItemAdd(item as CFDictionary, nil)
        guard status == errSecSuccess else { throw OwnKeyError.storage(status: status) }
    }

    func remove(for provider: AIProvider) throws {
        let status = SecItemDelete(query(for: provider) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw OwnKeyError.storage(status: status)
        }
    }
}
