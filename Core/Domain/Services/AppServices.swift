//
//  AppServices.swift
//  AiWriter — Core/Domain/Services
//
//  Routes each request:
//  1. If the user chose one of their own keys (Gemini or ChatGPT), every tool
//     runs on that key, straight from the device to the provider. Only when
//     the provider is down or busy (503…) and the backup model and the other
//     key fail too does it fall back to KIVO AI, on any plan (Own Key
//     plan included), when the server can do that tool. Out of credit: only
//     the other key is tried, never KIVO AI (see OwnKeyNotice).
//  2. Otherwise supported modes go to KIVO's backend and the rest fall
//     back to the offline model.
//  On the Own Key plan, KIVO's AI service is otherwise never used:
//  without a saved key the tools stop with a message instead.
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
        var result: String
        // Card and bank details stay on the iPhone: placeholders go to the AI,
        // the real values are put back into the result here.
        let masked = SensitiveDataMasker.mask(text)
        do {
            result = try await routed(masked.text, mode: mode, targetLanguage: targetLanguage, source: source)
            result = masked.restore(result)
            // For the profile in Settings. The offline model doesn't count.
            if OwnKeyRouting.activeProvider() != nil || Self.serverCanRun(mode) {
                WritingStatsStore.recordSuccess()
                if mode == .grammar { WritingStatsStore.recordGrammar(input: text, output: result) }
            }
        } catch {
            LastErrorLog.record(error, tool: mode.rawValue)  // for Contact support
            throw error
        }
        // A translation must not repeat the original ("ow -> yes").
        if mode == .transliterate || mode == .translate {
            result = EchoCleanup.strippingEcho(result, original: text)
        }
        // The user's English spelling (UK, Canada…). Not for a translation into
        // another language.
        if mode != .translate || RefinePrompts.languageName(targetLanguage) == "English" {
            result = SpellingConverter.convert(result, to: AppSettingsStore.shared.englishSpelling)
        }
        // Every sentence starts with a capital, like typed text, even in a lowercase
        // chat-style result, whatever the model or prompt version did.
        return SentenceCase.capitalizingSentences(result)
    }

    private func routed(_ text: String, mode: RefineMode, targetLanguage: String?,
                        source: String?) async throws -> String {
        let ownKeyOnly = mode == .compose && WritingSituation(rawValue: targetLanguage ?? "")?.needsOwnKey == true
        if OwnKeyRouting.activeProvider() != nil {
            guard AppSettingsStore.shared.aiConsent == .granted else { throw AIConsentError.required }
            do {
                return try await ownKey.refine(text, mode: mode, targetLanguage: targetLanguage, source: source)
            } catch let error as OwnKeyError where OwnKeyRouting.mayFallBackToKeyBrainAI(after: error)
                                                   && Self.serverCanRun(mode) && !ownKeyOnly {
                // Their providers are down or busy: KIVO AI, so the tap still works.
                guard let result = try? await remote.refine(text, mode: mode, targetLanguage: targetLanguage,
                                                            source: source) else { throw error }
                return result
            }
        }
        // Social posts: Gemini or ChatGPT only, never KIVO AI.
        if ownKeyOnly { throw SocialPostError.needsOwnKey }
        // Own Key plan: KIVO AI isn't included.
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

    /// Whether KIVO's server can do this tool right now.
    static func serverCanRun(_ mode: RefineMode) -> Bool {
        guard AppAPI.isConfigured else { return false }
        switch mode {
        case .translate: return RemoteConfigStore.shared.current.serverSupportsTranslate
        case .compose:   return RemoteConfigStore.shared.current.serverSupportsCompose
        default:         return mode.runsOnServer
        }
    }
}

/// Social posts run only on the user's own Gemini or ChatGPT key.
enum SocialPostError: LocalizedError {
    case needsOwnKey

    var errorDescription: String? {
        String(localized: "Social posts use your own Gemini or ChatGPT key. Add one in Settings › AI keys (Gemini has a free key).",
               comment: "Error when Social media post is used without the user's own AI key")
    }
}

/// Translating isn't on KIVO AI yet (see RemoteConfig.serverTranslate).
enum TranslateError: LocalizedError {
    case needsOwnKey

    var errorDescription: String? {
        String(localized: "Translating needs your own AI key for now. Add a free Gemini key in Settings › AI keys.",
               comment: "Error when Translate is used with KIVO AI, which can't translate yet")
    }
}

/// "Write for a situation" isn't on KIVO AI yet (RemoteConfig.serverCompose).
enum ComposeError: LocalizedError {
    case needsOwnKey

    var errorDescription: String? {
        String(localized: "Writing a whole message needs your own AI key for now. Add a free Gemini key in Settings › AI keys.",
               comment: "Error when Write for a situation is used with KIVO AI, which can't do it yet")
    }
}
