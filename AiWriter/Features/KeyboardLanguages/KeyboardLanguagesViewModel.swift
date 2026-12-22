//
//  KeyboardLanguagesViewModel.swift
//  AiWriter — Features/KeyboardLanguages
//
//  Settings › Keyboard languages: the languages the Key Brain keyboard types
//  itself, in one place. Tick the ones you want (the language key beside 123
//  cycles through them) and pick how each is typed.
//

import Foundation
import Combine

// MARK: - Models

struct KeyboardLanguageItem: Identifiable, Equatable {
    let language: KeyboardInputLanguage
    let isOn: Bool
    /// Ways to type it (empty for English), and the one chosen.
    let styles: [KeyboardTypingStyleOption]
    let styleID: String?

    var id: String { language.id }
    /// English is always there.
    var isLocked: Bool { language == .english }
    var chosenStyle: KeyboardTypingStyleOption? { styles.first { $0.id == styleID } ?? styles.first }
}

// MARK: - State Enums

enum KeyboardLanguagesState {
    case loading
    case data([KeyboardLanguageItem])
    case failure(Error)
}

// MARK: - ViewState

struct KeyboardLanguagesViewState {
    var languages: KeyboardLanguagesState = .loading
}

// MARK: - ViewModel

@MainActor
final class KeyboardLanguagesViewModel: ObservableObject {

    @Published var viewState = KeyboardLanguagesViewState()

    private let settings = AppSettingsStore.shared

    func load() {
        viewState.languages = .data(KeyboardInputLanguage.allCases.map { language in
            KeyboardLanguageItem(language: language,
                                 isOn: settings.isKeyboardLanguageOn(language),
                                 styles: language.styleOptions,
                                 styleID: settings.keyboardStyleID(for: language))
        })
    }

    func toggle(_ language: KeyboardInputLanguage) {
        guard language != .english else { return }
        settings.setKeyboardLanguage(language, isOn: !settings.isKeyboardLanguageOn(language))
        load()
    }

    func chooseStyle(_ styleID: String, for language: KeyboardInputLanguage) {
        settings.setKeyboardStyleID(styleID, for: language)
        load()
    }
}
