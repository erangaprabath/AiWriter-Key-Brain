//
//  KeyboardAppearanceViewModel.swift
//  AiWriter — Features/KeyboardAppearance
//
//  Live keyboard preview + layout and color pickers. Used in onboarding and
//  in Settings ▸ Keyboard appearance. Choices are saved to the App Group, so
//  the real keyboard picks them up the next time it opens.
//

import Foundation
import UIKit
import Combine

// MARK: - Models

struct KeyboardAppearance: Equatable {
    let style: KeyboardStyle
    let theme: KeyboardTheme
}

// MARK: - State Enums

enum KeyboardAppearanceState {
    case loading
    case data(KeyboardAppearance)
    case failure(Error)
}

// MARK: - ViewState

struct KeyboardAppearanceViewState {
    var appearance: KeyboardAppearanceState = .loading
}

// MARK: - ViewModel

@MainActor
final class KeyboardAppearanceViewModel: ObservableObject {

    @Published var viewState = KeyboardAppearanceViewState()

    /// The real keyboard UI, running on an in-memory text field.
    let previewEditor: PreviewTextEditor
    let previewKeyboard: KeyboardViewModel

    private let settings: AppSettingsStore

    init(settings: AppSettingsStore = .shared) {
        let editor = PreviewTextEditor(text: "i want go meeting tmrw morning, can u share link pls")
        self.previewEditor = editor
        // Offline model: the demo never sends text anywhere (no consent needed yet).
        self.previewKeyboard = KeyboardViewModel(editor: editor, service: DummyRefineService(), enforcesSubscription: false,
                                                  switchesEngines: false, replyService: DummyReplyService())
        self.settings = settings
    }

    func load() {
        viewState.appearance = .data(KeyboardAppearance(
            style: settings.keyboardStyle,
            theme: settings.keyboardTheme
        ))
        previewEditor.prefersDarkKeyboard = Self.iPhoneUsesDarkMode()
        previewKeyboard.reloadSettings()
    }

    /// The iPhone's own light/dark setting. (Key Brain itself always draws
    /// light, but the screen reports the system setting.)
    private static func iPhoneUsesDarkMode() -> Bool {
        let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first
        let screen = scene?.screen
        return screen?.traitCollection.userInterfaceStyle == .dark
    }

    func select(style: KeyboardStyle) {
        settings.keyboardStyle = style
        previewKeyboard.closePanel()
        load()
    }

    func select(theme: KeyboardTheme) {
        settings.keyboardTheme = theme
        load()
    }
}
