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

    /// The English spelling the user picked, or nil to follow the iPhone's
    /// region (see EnglishSpelling.forRegion). Shared with the keyboard.
    var chosenEnglishSpelling: EnglishSpelling? {
        get { defaults.string(forKey: Key.englishSpelling).flatMap(EnglishSpelling.init(rawValue:)) }
        set {
            if let newValue { defaults.set(newValue.rawValue, forKey: Key.englishSpelling) }
            else { defaults.removeObject(forKey: Key.englishSpelling) }
        }
    }

    /// The spelling in use: the user's choice, else the region's.
    var englishSpelling: EnglishSpelling { chosenEnglishSpelling ?? .forCurrentRegion }

    private enum Key {
        static let selectedMode = "selectedMode"
        static let didCompleteOnboarding = "didCompleteOnboarding"
        static let isPro = "isPro"
        static let hasOwnKeyPlan = "hasOwnKeyPlan"
        static let keyboardHasFullAccess = "keyboardHasFullAccess"
        static let keyboardStyle = "keyboardStyle"
        static let keyboardTheme = "keyboardTheme"
        static let aiConsent = "aiConsent"
        static let aiConsentVersion = "aiConsentVersion"
        static let aiEngine = "ownKey.engine"
        static let replyOfferedCopy = "reply.offeredCopyCount"
        static let learnedWordsReset = "keyboard.learnedWordsReset"
        static let appLanguage = "appLanguage"
        static let userProfile = "userProfile"
        static let convertsOnReturn = "keyboard.convertsOnReturn"
        static let predictsNextWord = "keyboard.predictsNextWord"
        static let autocorrects = "keyboard.autocorrects"
        static let keyTaps = "keyboard.keyTaps"
        static let swipeTyping = "keyboard.swipeTyping"
        static let sinhalaKeyboard = "keyboard.sinhala"
        static let sinhalaStyle = "keyboard.sinhalaStyle"
        static let inputLanguage = "keyboard.inputLanguage"
        static let tamilKeyboard = "keyboard.tamil"
        static let tamilStyle = "keyboard.tamilStyle"
        static let hindiKeyboard = "keyboard.hindi"
        static let hindiStyle = "keyboard.hindiStyle"
        static let marathiKeyboard = "keyboard.marathi"
        static let marathiStyle = "keyboard.marathiStyle"
        static let nepaliKeyboard = "keyboard.nepali"
        static let nepaliStyle = "keyboard.nepaliStyle"
        static let frenchKeyboard = "keyboard.french"
        static let frenchStyle = "keyboard.frenchStyle"
        static let englishSpelling = "englishSpelling"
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

    /// After a space, the suggestion bar offers likely next words. On unless
    /// turned off in Settings.
    var predictsNextWord: Bool {
        get { defaults.object(forKey: Key.predictsNextWord) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.predictsNextWord) }
    }

    /// The keyboard fixes a missing or swapped letter when a word is finished
    /// (from the user's own words; see WordCorrector). On unless turned off.
    var autocorrects: Bool {
        get { defaults.object(forKey: Key.autocorrects) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.autocorrects) }
    }

    /// Slide across the letters to type a word (English). On unless turned off.
    var swipeTyping: Bool {
        get { defaults.object(forKey: Key.swipeTyping) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.swipeTyping) }
    }

    /// A light haptic tap on every key press. On unless turned off.
    var keyTaps: Bool {
        get { defaults.object(forKey: Key.keyTaps) as? Bool ?? true }
        set { defaults.set(newValue, forKey: Key.keyTaps) }
    }

    /// Sinhala on the keyboard (a key beside 123 switches English ↔ Sinhala).
    /// Off unless turned on in Settings, or picked as their typing language
    /// in onboarding.
    var sinhalaKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.sinhalaKeyboard) as? Bool ?? (userProfile.typing == .sinhala) }
        set { defaults.set(newValue, forKey: Key.sinhalaKeyboard) }
    }

    /// Phonetic (default) or Sinhala keys (Wijesekara).
    var sinhalaKeyboardStyle: SinhalaKeyboardStyle {
        get { defaults.string(forKey: Key.sinhalaStyle).flatMap(SinhalaKeyboardStyle.init(rawValue:)) ?? .phonetic }
        set { defaults.set(newValue.rawValue, forKey: Key.sinhalaStyle) }
    }

    /// Tamil on the keyboard (the language key cycles to it).
    /// On by default for people who said they type Tamil.
    var tamilKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.tamilKeyboard) as? Bool ?? (userProfile.typing == .tamil) }
        set { defaults.set(newValue, forKey: Key.tamilKeyboard) }
    }

    /// Phonetic (default) or Tamil keys (Tamil99).
    var tamilKeyboardStyle: TamilKeyboardStyle {
        get { defaults.string(forKey: Key.tamilStyle).flatMap(TamilKeyboardStyle.init(rawValue:)) ?? .phonetic }
        set { defaults.set(newValue.rawValue, forKey: Key.tamilStyle) }
    }

    /// Hindi on the keyboard (the language key cycles to it).
    /// On by default for people who said they type Hindi.
    var hindiKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.hindiKeyboard) as? Bool ?? (userProfile.typing == .hindi) }
        set { defaults.set(newValue, forKey: Key.hindiKeyboard) }
    }

    /// Marathi on the keyboard (the language key cycles to it). Off until
    /// turned on: Marathi isn't one of the languages onboarding offers.
    var marathiKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.marathiKeyboard) as? Bool ?? false }
        set { defaults.set(newValue, forKey: Key.marathiKeyboard) }
    }

    /// Nepali on the keyboard (the language key cycles to it).
    /// On by default for people who said they type Nepali.
    var nepaliKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.nepaliKeyboard) as? Bool ?? (userProfile.typing == .nepali) }
        set { defaults.set(newValue, forKey: Key.nepaliKeyboard) }
    }

    /// How Hindi, Marathi or Nepali is typed: Phonetic (default) or its keys (InScript).
    func devanagariKeyboardStyle(for language: DevanagariLanguage) -> DevanagariKeyboardStyle {
        defaults.string(forKey: Self.styleKey(for: language)).flatMap(DevanagariKeyboardStyle.init(rawValue:)) ?? .phonetic
    }

    func setDevanagariKeyboardStyle(_ style: DevanagariKeyboardStyle, for language: DevanagariLanguage) {
        defaults.set(style.rawValue, forKey: Self.styleKey(for: language))
    }

    private static func styleKey(for language: DevanagariLanguage) -> String {
        switch language {
        case .hindi: return Key.hindiStyle
        case .marathi: return Key.marathiStyle
        case .nepali: return Key.nepaliStyle
        }
    }

    /// French on the keyboard (the language key cycles to it).
    /// On by default for people who said they type French.
    var frenchKeyboardEnabled: Bool {
        get { defaults.object(forKey: Key.frenchKeyboard) as? Bool ?? (userProfile.typing == .french) }
        set { defaults.set(newValue, forKey: Key.frenchKeyboard) }
    }

    /// AZERTY (default) or QWERTY.
    var frenchKeyboardStyle: FrenchKeyboardStyle {
        get { defaults.string(forKey: Key.frenchStyle).flatMap(FrenchKeyboardStyle.init(rawValue:)) ?? .azerty }
        set { defaults.set(newValue.rawValue, forKey: Key.frenchStyle) }
    }

    /// A keyboard language is on (English always is).
    func isKeyboardLanguageOn(_ language: KeyboardInputLanguage) -> Bool {
        switch language {
        case .english: return true
        case .sinhala: return sinhalaKeyboardEnabled
        case .tamil: return tamilKeyboardEnabled
        case .hindi: return hindiKeyboardEnabled
        case .marathi: return marathiKeyboardEnabled
        case .nepali: return nepaliKeyboardEnabled
        case .french: return frenchKeyboardEnabled
        }
    }

    func setKeyboardLanguage(_ language: KeyboardInputLanguage, isOn: Bool) {
        switch language {
        case .english: break
        case .sinhala: sinhalaKeyboardEnabled = isOn
        case .tamil: tamilKeyboardEnabled = isOn
        case .hindi: hindiKeyboardEnabled = isOn
        case .marathi: marathiKeyboardEnabled = isOn
        case .nepali: nepaliKeyboardEnabled = isOn
        case .french: frenchKeyboardEnabled = isOn
        }
    }

    /// How a keyboard language is typed: an id from its `styleOptions`.
    func keyboardStyleID(for language: KeyboardInputLanguage) -> String? {
        switch language {
        case .english: return nil
        case .sinhala: return sinhalaKeyboardStyle.rawValue
        case .tamil: return tamilKeyboardStyle.rawValue
        case .hindi, .marathi, .nepali:
            guard let script = language.devanagari else { return nil }
            return devanagariKeyboardStyle(for: script).rawValue
        case .french: return frenchKeyboardStyle.rawValue
        }
    }

    func setKeyboardStyleID(_ id: String, for language: KeyboardInputLanguage) {
        switch language {
        case .english: break
        case .sinhala: if let style = SinhalaKeyboardStyle(rawValue: id) { sinhalaKeyboardStyle = style }
        case .tamil: if let style = TamilKeyboardStyle(rawValue: id) { tamilKeyboardStyle = style }
        case .hindi, .marathi, .nepali:
            if let script = language.devanagari, let style = DevanagariKeyboardStyle(rawValue: id) {
                setDevanagariKeyboardStyle(style, for: script)
            }
        case .french: if let style = FrenchKeyboardStyle(rawValue: id) { frenchKeyboardStyle = style }
        }
    }

    /// The languages the keyboard switches between: English, plus the ones turned on.
    var keyboardInputLanguages: [KeyboardInputLanguage] {
        KeyboardInputLanguage.allCases.filter(isKeyboardLanguageOn)
    }

    /// The language the keyboard was last typing in, so it opens in the same
    /// one. Written by the keyboard (needs Full Access to stick).
    var keyboardInputLanguage: KeyboardInputLanguage {
        get {
            let saved = defaults.string(forKey: Key.inputLanguage).flatMap(KeyboardInputLanguage.init(rawValue:)) ?? .english
            return keyboardInputLanguages.contains(saved) ? saved : .english
        }
        set { defaults.set(newValue.rawValue, forKey: Key.inputLanguage) }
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

    /// What the consent screen discloses. Raise it when that changes (a new
    /// AI company, more data sent) so everyone who allowed before is asked
    /// again. 2: names Google (Gemini) and OpenAI (ChatGPT).
    static let aiConsentVersion = 2

    /// Permission to send text to Google (Gemini) and OpenAI (ChatGPT) for AI
    /// processing (shared with the keyboard). "Allowed" given for an older
    /// version of the screen counts as not asked yet.
    var aiConsent: AIConsent {
        get {
            let consent = defaults.string(forKey: Key.aiConsent).flatMap(AIConsent.init(rawValue:)) ?? .unknown
            if consent == .granted, defaults.integer(forKey: Key.aiConsentVersion) < Self.aiConsentVersion { return .unknown }
            return consent
        }
        set {
            defaults.set(newValue.rawValue, forKey: Key.aiConsent)
            defaults.set(Self.aiConsentVersion, forKey: Key.aiConsentVersion)
        }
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
