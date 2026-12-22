//
//  OwnKeyRouting.swift
//  AiWriter — Core/Domain/Services
//
//  Decides whether AI tools run on one of the user's own keys, and which
//  model it uses. Shared by the app and the keyboard.
//

import Foundation

enum OwnKeyRouting {

    /// The provider AI tools run on: the one the user chose, as long as its key
    /// is still saved. nil means Key Brain's own AI service is used.
    /// On the Own Key plan (no Key Brain AI), a saved key is used even if
    /// "Key Brain AI" is still selected.
    static func activeProvider(store: OwnKeyStoring? = nil, settings: AppSettingsStore? = nil) -> AIProvider? {
        guard FeatureFlags.ownAPIKey else { return nil }
        let store = store ?? KeychainOwnKeyStore()
        let settings = settings ?? .shared
        func hasKey(_ provider: AIProvider) -> Bool { ((try? store.savedKey(for: provider)) ?? nil) != nil }
        if let provider = settings.aiEngine.provider, hasKey(provider) { return provider }
        if !keyBrainAIAllowed(settings: settings) { return AIProvider.allCases.first(where: hasKey) }
        return nil
    }

    /// Whether Key Brain's own AI may be used. Not on the Own Key plan, which
    /// only covers the user's own keys. (Users with no plan are stopped by the
    /// paywall in the app and the subscription lock in the keyboard.)
    static func keyBrainAIAllowed(settings: AppSettingsStore? = nil) -> Bool {
        let settings = settings ?? .shared
        return settings.isPro || !settings.hasOwnKeyPlan
    }

    /// Whether an own-key failure should be retried on Key Brain AI: the
    /// provider was down or busy (503…), and the backup model and the other
    /// key (OwnKeyRefineService) failed too. Any plan, Own Key plan included.
    /// Never when the key is wrong or out of credit: then only the user's
    /// other key is tried, and they're told their credit ran out.
    static func mayFallBackToKeyBrainAI(after error: OwnKeyError) -> Bool {
        error.isTemporary
    }

    /// Recommended models, best first: from the remote config when it lists
    /// any, otherwise the ones built into the app.
    static func preferredModels(for provider: AIProvider) -> [String] {
        RemoteConfigStore.shared.current.ownKeyModels(for: provider) ?? provider.defaultModels
    }

    /// The models the key can use that haven't failed a test request.
    static func usableModels(for provider: AIProvider, settings: AppSettingsStore? = nil) -> [String] {
        let settings = settings ?? .shared
        let bad = Set(settings.unsupportedOwnKeyModels(for: provider))
        return settings.ownKeyModels(for: provider).filter { !bad.contains($0) }
    }

    /// The best recommended model this key can use; else the first model the
    /// key lists; else (list not loaded yet) the first recommended model.
    static func recommendedModel(for provider: AIProvider, available: [String]) -> String {
        let preferred = preferredModels(for: provider)
        return preferred.first(where: available.contains)
            ?? available.first
            ?? preferred.first
            ?? provider.defaultModels[0]
    }

    /// The model to send requests to: the user's pick, else the recommended one.
    static func model(for provider: AIProvider, settings: AppSettingsStore? = nil) -> String {
        let settings = settings ?? .shared
        let usable = usableModels(for: provider, settings: settings)
        if let picked = settings.ownKeyModel(for: provider), !picked.isEmpty,
           usable.isEmpty || usable.contains(picked) {
            return picked
        }
        return recommendedModel(for: provider, available: usable)
    }
}
