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

    static func current() -> SettingsLanguage {
        SettingsLanguage(currentName: AppLanguage.nativeName(AppLanguage.code))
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
            convertsOnReturn: AppSettingsStore.shared.convertsOnReturn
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

    func clearLearnedWords() {
        AppSettingsStore.shared.learnedWordsResetToken = UUID().uuidString
    }

    func openSystemSettings() {
        KeyboardSetup.openSystemSettings()
    }
}
