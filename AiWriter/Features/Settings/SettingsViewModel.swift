//
//  SettingsViewModel.swift
//  AiWriter — Features/Settings
//

import Foundation
import Combine

// MARK: - Models

struct SettingsKeyboard: Equatable {
    let status: KeyboardSetupStatus
    let style: KeyboardStyle
    let theme: KeyboardTheme
    let quickTools: [QuickTool]
    /// Where Translate puts copied messages.
    let translateLanguage: Language
    /// Return turns a message typed in their language into English first.
    let convertsOnReturn: Bool
    /// The suggestion bar offers the next word after a space.
    let predictsNextWord: Bool
    /// The keyboard fixes a missing or swapped letter when a word is finished.
    var autocorrects: Bool = true
    /// A light haptic tap on every key press.
    var keyTaps: Bool = true
    /// Slide across the letters to type a word.
    var swipeTyping: Bool = true
    /// The languages the keyboard types (English first); the language key
    /// switches between them.
    let keyboardLanguages: [KeyboardInputLanguage]

    /// "English, Sinhala, Tamil"
    var keyboardLanguagesSummary: String {
        keyboardLanguages.map(\.displayName).formatted(.list(type: .and, width: .narrow))
    }

    /// "To English · Friendly · Grammar"
    var quickToolsSummary: String {
        quickTools.map(\.shortTitle).joined(separator: " · ")
    }

    var appearanceSummary: String {
        String(localized: "\(style.title) · \(theme.title)",
               comment: "Keyboard appearance summary in Settings: keyboard style, then color theme")
    }
}

struct SettingsInfo: Equatable {
    let isConnected: Bool
    let version: String
}

/// The user's own AI keys, as shown on the Settings row.
struct SettingsOwnKey: Equatable {
    /// The provider AI tools run on, or nil for Key Brain AI.
    let inUse: AIProvider?
    /// At least one key is saved (it may not be the one in use).
    let hasSavedKey: Bool

    var statusText: String {
        if let inUse { return inUse.shortName }
        return hasSavedKey ? "Key Brain AI" : String(localized: "Not set", comment: "Settings value: nothing chosen yet")
    }

    var isActive: Bool { inUse != nil }
}

/// The language Key Brain is shown in: the iPhone's, or one picked for
/// Key Brain only (see AppLanguage).
struct SettingsLanguage: Equatable {
    /// The language's own name, e.g. "සිංහල", "Español", "English".
    let currentName: String
    /// The English spelling the user picked; nil follows the iPhone's region.
    let chosenSpelling: EnglishSpelling?
    /// The spelling in use (the choice, or the region's).
    let spelling: EnglishSpelling
    /// What "Automatic" means on this iPhone.
    let regionSpelling: EnglishSpelling

    static func current() -> SettingsLanguage {
        SettingsLanguage(currentName: AppLanguage.nativeName(AppLanguage.code),
                         chosenSpelling: AppSettingsStore.shared.chosenEnglishSpelling,
                         spelling: AppSettingsStore.shared.englishSpelling,
                         regionSpelling: .forCurrentRegion)
    }
}

// MARK: - State Enums

enum SettingsInfoState {
    case loading
    case data(SettingsInfo)
    case failure(Error)
}

enum SettingsKeyboardState {
    case loading
    case data(SettingsKeyboard)
    case failure(Error)
}

enum SettingsOwnKeyState {
    case loading
    case data(SettingsOwnKey)
    case failure(Error)
}

enum SettingsLanguageState {
    case loading
    case data(SettingsLanguage)
    case failure(Error)
}

// MARK: - ViewState

struct SettingsViewState {
    var info: SettingsInfoState = .loading
    var keyboard: SettingsKeyboardState = .loading
    var ownKey: SettingsOwnKeyState = .loading
    var language: SettingsLanguageState = .loading
}

// MARK: - ViewModel

@MainActor
final class SettingsViewModel: ObservableObject {

    @Published var viewState = SettingsViewState()

    private let ownKeyStore: OwnKeyStoring = KeychainOwnKeyStore()

    func load() async {
        loadKeyboard()
        loadOwnKey()
        loadLanguage()
        let bundle = Bundle.main.infoDictionary
        let version = bundle?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = bundle?["CFBundleVersion"] as? String
        viewState.info = .data(SettingsInfo(
            isConnected: AppAPI.isConfigured,
            version: build.map { "\(version) (\($0))" } ?? version
        ))
    }

    func loadKeyboard() {
        viewState.keyboard = .data(SettingsKeyboard(
            status: KeyboardSetup.currentStatus(),
            style: AppSettingsStore.shared.keyboardStyle,
            theme: AppSettingsStore.shared.keyboardTheme,
            quickTools: AppSettingsStore.shared.userProfile.keyboardQuickTools,
            translateLanguage: AppSettingsStore.shared.userProfile.translateLanguage,
            convertsOnReturn: AppSettingsStore.shared.convertsOnReturn,
            predictsNextWord: AppSettingsStore.shared.predictsNextWord,
            autocorrects: AppSettingsStore.shared.autocorrects,
            keyTaps: AppSettingsStore.shared.keyTaps,
            swipeTyping: AppSettingsStore.shared.swipeTyping,
            keyboardLanguages: AppSettingsStore.shared.keyboardInputLanguages
        ))
    }

    func loadOwnKey() {
        do {
            let hasSavedKey = try AIProvider.allCases.contains { try ownKeyStore.savedKey(for: $0) != nil }
            viewState.ownKey = .data(SettingsOwnKey(
                inUse: OwnKeyRouting.activeProvider(store: ownKeyStore),
                hasSavedKey: hasSavedKey
            ))
        } catch {
            viewState.ownKey = .failure(error)
        }
    }

    func loadLanguage() {
        viewState.language = .data(.current())
    }

    /// nil = follow the iPhone's region. The keyboard picks it up next time it opens.
    func chooseEnglishSpelling(_ spelling: EnglishSpelling?) {
        AppSettingsStore.shared.chosenEnglishSpelling = spelling
        loadLanguage()
    }

    /// The keyboard keeps its learned words in its own storage; this tells it
    /// to erase them the next time it opens.
    var translateLanguage: Language { AppSettingsStore.shared.userProfile.translateLanguage }

    func chooseTranslateLanguage(_ language: Language) {
        var profile = AppSettingsStore.shared.userProfile
        profile.translateTo = language.code
        AppSettingsStore.shared.userProfile = profile
        loadKeyboard()
    }

    func setConvertsOnReturn(_ isOn: Bool) {
        AppSettingsStore.shared.convertsOnReturn = isOn
        loadKeyboard()
    }

    func setKeyTaps(_ isOn: Bool) {
        AppSettingsStore.shared.keyTaps = isOn
        loadKeyboard()
    }

    func setSwipeTyping(_ isOn: Bool) {
        AppSettingsStore.shared.swipeTyping = isOn
        loadKeyboard()
    }

    func setAutocorrects(_ isOn: Bool) {
        AppSettingsStore.shared.autocorrects = isOn
        loadKeyboard()
    }

    func setPredictsNextWord(_ isOn: Bool) {
        AppSettingsStore.shared.predictsNextWord = isOn
        loadKeyboard()
    }

    func clearLearnedWords() {
        AppSettingsStore.shared.learnedWordsResetToken = UUID().uuidString
    }

    func openSystemSettings() {
        KeyboardSetup.openSystemSettings()
    }
}
