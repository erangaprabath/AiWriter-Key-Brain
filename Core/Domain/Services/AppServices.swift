//
//  AppServices.swift
//  AiWriter — Core/Domain/Services
//
//  Routes each request:
//  1. If the user chose one of their own keys (Gemini or ChatGPT), every tool
//     runs on that key, straight from the device to the provider. Key Brain's
//     own AI service is not used at all, even if the key fails.
//  2. Otherwise supported modes go to Key Brain's backend and the rest fall
//     back to the offline model.
//  On the Own Key plan, Key Brain's AI service is never used: without a saved
//  key the tools stop with a message instead.
//  Nothing is sent anywhere without the user's AI-processing consent.
//

import Foundation

enum AppServices {
    static let refine: AIRefineService = RoutingRefineService()
    static let replies: ReplySuggesting = RoutingReplyService()
}

/// Sends API-supported modes to the remote backend; the rest to the dummy.
struct RoutingRefineService: AIRefineService {

    private let remote = RemoteRefineService()
    private let ownKey = OwnKeyRefineService()
    private let dummy = DummyRefineService()

    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String {
        if OwnKeyRouting.activeProvider() != nil {
            guard AppSettingsStore.shared.aiConsent == .granted else { throw AIConsentError.required }
            return try await ownKey.refine(text, mode: mode, targetLanguage: targetLanguage, source: source)
        }
        // Own Key plan: Key Brain AI isn't included.
        guard OwnKeyRouting.keyBrainAIAllowed() else { throw OwnKeyError.keyBrainAINotIncluded }
        // No made-up translations: until the server translates, say what works.
        if mode == .translate, !RemoteConfigStore.shared.current.serverSupportsTranslate {
            throw TranslateError.needsOwnKey
        }
        if mode == .compose, !RemoteConfigStore.shared.current.serverSupportsCompose {
            throw ComposeError.needsOwnKey
        }
        if AppAPI.isConfigured, mode.runsOnServer || mode == .translate || mode == .compose {
            guard AppSettingsStore.shared.aiConsent == .granted else { throw AIConsentError.required }
            return try await remote.refine(text, mode: mode, targetLanguage: targetLanguage, source: source)
        }
        return try await dummy.refine(text, mode: mode, targetLanguage: targetLanguage, source: source)
    }
}

/// Translating isn't on Key Brain AI yet (see RemoteConfig.serverTranslate).
enum TranslateError: LocalizedError {
    case needsOwnKey

    var errorDescription: String? {
        String(localized: "Translating needs your own AI key for now. Add a free Gemini key in Settings › AI keys.",
               comment: "Error when Translate is used with Key Brain AI, which can't translate yet")
    }
}

/// "Write for a situation" isn't on Key Brain AI yet (RemoteConfig.serverCompose).
enum ComposeError: LocalizedError {
    case needsOwnKey

    var errorDescription: String? {
        String(localized: "Writing a whole message needs your own AI key for now. Add a free Gemini key in Settings › AI keys.",
               comment: "Error when Write for a situation is used with Key Brain AI, which can't do it yet")
    }
}
