//
//  AppSettingsStore.swift
//  AiWriter — Core/Data/Settings
//
//  Lightweight persistence for user preferences. (The API is configured in
//  code via AppAPI, so there is no user-facing API config here.)
//

import Foundation

final class AppSettingsStore: @unchecked Sendable {

    static let shared = AppSettingsStore()

    private let defaults: UserDefaults

    init(defaults: UserDefaults = AppGroup.defaults) {
        self.defaults = defaults
    }

    private enum Key {
        static let selectedMode = "selectedMode"
        static let didCompleteOnboarding = "didCompleteOnboarding"
        static let isPro = "isPro"
        static let hasOwnKeyPlan = "hasOwnKeyPlan"
        static let keyboardHasFullAccess = "keyboardHasFullAccess"
        static let keyboardStyle = "keyboardStyle"
        static let keyboardTheme = "keyboardTheme"
        static let aiConsent = "aiConsent"
        static let aiEngine = "ownKey.engine"
        static let replyOfferedCopy = "reply.offeredCopyCount"
        static let learnedWordsReset = "keyboard.learnedWordsReset"
        static let appLanguage = "appLanguage"
        static let userProfile = "userProfile"
        static let convertsOnReturn = "keyboard.convertsOnReturn"
        static func ownKeyModel(_ provider: AIProvider) -> String { "ownKey.model.\(provider.rawValue)" }
        static func ownKeyModels(_ provider: AIProvider) -> String { "ownKey.models.\(provider.rawValue)" }
        static func ownKeyBadModels(_ provider: AIProvider) -> String { "ownKey.badModels.\(provider.rawValue)" }
    }

    /// The mode the user last used.
    var selectedMode: RefineMode {
        get {
            guard let raw = defaults.string(forKey: Key.selectedMode),
                  let value = RefineMode(rawValue: raw) else { return .grammar }
            return value
        }
        set { defaults.set(newValue.rawValue, forKey: Key.selectedMode) }
    }

    /// The interface language picked for Key Brain only (e.g. "si"), or nil
    /// to follow the iPhone. Written by the app, read by the keyboard.
    var appLanguage: String? {
        get { defaults.string(forKey: Key.appLanguage) }
        set {
            if let newValue { defaults.set(newValue, forKey: Key.appLanguage) }
            else { defaults.removeObject(forKey: Key.appLanguage) }
        }
    }

    /// Name, typing language, goals and favourite tone from onboarding.
    /// Written by the app, read by the keyboard.
    var userProfile: UserProfile {
        get {
            guard let data = defaults.data(forKey: Key.userProfile),
                  let profile = try? JSONDecoder().decode(UserProfile.self, from: data) else { return UserProfile() }
            return profile
        }
        set { defaults.set(try? JSONEncoder().encode(newValue), forKey: Key.userProfile) }
    }

    /// Whether the user has an active Pro entitlement. Written by the app
    /// (from RevenueCat) and read by the keyboard extension, which can't run
    /// purchases itself.
    /// Return on a message typed in another language (Singlish, Hinglish…)
    /// turns it into English first; Return again sends or starts a new line.
    /// On unless turned off in Settings.
    var convertsOnReturn: Bool {
        get { defaults.object(forKey: Key.convertsOnReturn) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.convertsOnReturn) }
    }

    var isPro: Bool {
        get { defaults.bool(forKey: Key.isPro) }
        set { defaults.set(newValue, forKey: Key.isPro) }
    }

    /// Whether the user has the Own Key plan ($0.99): AI tools work only on
    /// their own Gemini or ChatGPT key; Key Brain AI isn't included. Written
    /// by the app (from RevenueCat), read by the keyboard. False for Pro users.
    var hasOwnKeyPlan: Bool {
        get { defaults.bool(forKey: Key.hasOwnKeyPlan) }
        set { defaults.set(newValue, forKey: Key.hasOwnKeyPlan) }
    }

    /// Set by the keyboard extension each time it appears. Without Full Access
    /// the extension can't write to the App Group, so `false` also means
    /// "not confirmed yet".
    var keyboardHasFullAccess: Bool {
        get { defaults.bool(forKey: Key.keyboardHasFullAccess) }
        set { defaults.set(newValue, forKey: Key.keyboardHasFullAccess) }
    }

    /// Typing + AI (default) or AI only. Note: without Full Access the keyboard
    /// can't read the App Group, so it falls back to the default.
    var keyboardStyle: KeyboardStyle {
        get {
            guard let raw = defaults.string(forKey: Key.keyboardStyle),
                  let style = KeyboardStyle(rawValue: raw) else { return .typingAndAI }
            return style
        }
        set { defaults.set(newValue.rawValue, forKey: Key.keyboardStyle) }
    }

    /// Keyboard color theme (default: Auto — looks like Apple's keyboard).
    /// Every theme follows light/dark mode.
    var keyboardTheme: KeyboardTheme {
        get {
            guard let raw = defaults.string(forKey: Key.keyboardTheme),
                  let theme = KeyboardTheme(rawValue: raw) else { return .auto }
            return theme
        }
        set { defaults.set(newValue.rawValue, forKey: Key.keyboardTheme) }
    }

    /// Permission to send text to the external AI service (shared with the keyboard).
    var aiConsent: AIConsent {
        get { defaults.string(forKey: Key.aiConsent).flatMap(AIConsent.init(rawValue:)) ?? .unknown }
        set { defaults.set(newValue.rawValue, forKey: Key.aiConsent) }
    }

    /// The copy (pasteboard change count) the keyboard last offered a reply
    /// for, so the "Reply to copied message" button shows once per new copy.
    /// Changed by Settings › Clear learned words; the keyboard erases its
    /// learned words when it sees a new value.
    var learnedWordsResetToken: String? {
        get { defaults.string(forKey: Key.learnedWordsReset) }
        set { defaults.set(newValue, forKey: Key.learnedWordsReset) }
    }

    var replyOfferedCopyCount: Int? {
        get { defaults.object(forKey: Key.replyOfferedCopy) as? Int }
        set { defaults.set(newValue, forKey: Key.replyOfferedCopy) }
    }

    // MARK: - Own AI keys
    // The keys themselves are in the Keychain (see OwnKeyStore), never here.
    // These settings are shared with the keyboard.

    /// What AI tools run on: Key Brain's AI service (the default) or one of
    /// the user's own keys. Check that the key is still saved before using it
    /// (see OwnKeyRouting).
    var aiEngine: AIEngine {
        get { AIEngine(storedValue: defaults.string(forKey: Key.aiEngine)) }
        set { defaults.set(newValue.storedValue, forKey: Key.aiEngine) }
    }

    /// The model the user picked for this provider (nil = the recommended one).
    func ownKeyModel(for provider: AIProvider) -> String? {
        defaults.string(forKey: Key.ownKeyModel(provider))
    }

    func setOwnKeyModel(_ model: String?, for provider: AIProvider) {
        defaults.set(model, forKey: Key.ownKeyModel(provider))
    }

    /// The models this provider's key could use when it was last checked.
    func ownKeyModels(for provider: AIProvider) -> [String] {
        defaults.stringArray(forKey: Key.ownKeyModels(provider)) ?? []
    }

    func setOwnKeyModels(_ models: [String], for provider: AIProvider) {
        defaults.set(models, forKey: Key.ownKeyModels(provider))
    }

    /// Models that failed a test request with this provider's key, so they
    /// are left out of the list. Cleared when the key is replaced or removed.
    func unsupportedOwnKeyModels(for provider: AIProvider) -> [String] {
        defaults.stringArray(forKey: Key.ownKeyBadModels(provider)) ?? []
    }

    func markOwnKeyModelUnsupported(_ model: String, for provider: AIProvider) {
        var models = unsupportedOwnKeyModels(for: provider)
        guard !models.contains(model) else { return }
        models.append(model)
        defaults.set(models, forKey: Key.ownKeyBadModels(provider))
    }

    func clearUnsupportedOwnKeyModels(for provider: AIProvider) {
        defaults.removeObject(forKey: Key.ownKeyBadModels(provider))
    }
}
