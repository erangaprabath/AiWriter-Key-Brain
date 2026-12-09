//
//  OwnKeySetup.swift
//  KeyBrainMac — Services
//
//  Saving and removing the user's own Gemini/ChatGPT key, shared by the
//  Welcome window and Settings. The key is checked with the provider (its
//  model list) before it is saved to the Keychain. Key Brain never sees it.
//

import Foundation

struct OwnKeySetup {

    let settings: AppSettingsStore
    let store: OwnKeyStoring
    let validator: OwnKeyValidating

    init(settings: AppSettingsStore? = nil, store: OwnKeyStoring? = nil, validator: OwnKeyValidating? = nil) {
        self.settings = settings ?? .shared
        self.store = store ?? KeychainOwnKeyStore()
        self.validator = validator ?? RemoteOwnKeyValidator()
    }

    /// On the Mac, AI always runs on the user's own key: Gemini unless they chose ChatGPT.
    var provider: AIProvider {
        get { settings.aiEngine.provider ?? .gemini }
        nonmutating set { settings.aiEngine = .own(newValue) }
    }

    func savedKey() throws -> SavedOwnKey? {
        try store.savedKey(for: provider)
    }

    var hasKey: Bool { ((try? savedKey()) ?? nil) != nil }

    func save(_ rawKey: String) async throws {
        let key = rawKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard key.count >= 20, !key.contains(" ") else { throw OwnKeyError.malformed }
        let provider = provider
        let models = try await validator.availableModels(for: key, provider: provider)
        try store.save(key, for: provider)
        settings.setOwnKeyModels(models, for: provider)
        settings.clearUnsupportedOwnKeyModels(for: provider)
        settings.aiEngine = .own(provider)
    }

    func remove() throws {
        try store.remove(for: provider)
        settings.setOwnKeyModels([], for: provider)
        settings.setOwnKeyModel(nil, for: provider)
        settings.clearUnsupportedOwnKeyModels(for: provider)
    }
}
