//
//  LanguagePickerViewModel.swift
//  AiWriter — Features/LanguagePicker
//
//  Lets people use Key Brain in a different language from their iPhone, or
//  keep it the same. Opened from onboarding and from Settings.
//

import Foundation
import Combine

// MARK: - Models

struct LanguageOption: Identifiable, Equatable {
    /// The language code, or nil for "Same as iPhone".
    let code: String?
    /// The language's own name ("සිංහල"), or "Same as iPhone".
    let title: String
    /// The name in the current language ("Sinhala"), or for "Same as iPhone"
    /// the iPhone's language. Nil when it would repeat the title.
    let detail: String?
    let isSelected: Bool

    var id: String { code ?? "system" }

    /// "Same as iPhone", then every language Key Brain is translated into.
    static func all() -> [LanguageOption] {
        let choice = AppLanguage.choice
        let sameAsIPhone = LanguageOption(
            code: nil,
            title: String(localized: "Same as iPhone", comment: "Language list: follow the iPhone's language"),
            detail: AppLanguage.nativeName(AppLanguage.systemCode),
            isSelected: choice == nil
        )
        let languages = AppLanguage.supported.map { code in
            let native = AppLanguage.nativeName(code)
            let local = AppLanguage.localizedName(code)
            return LanguageOption(code: code, title: native,
                                  detail: local == native ? nil : local,
                                  isSelected: choice == code)
        }
        return [sameAsIPhone] + languages
    }
}

// MARK: - State Enums

enum LanguagePickerLanguagesState {
    case loading
    case data([LanguageOption])
    case failure(Error)
}

// MARK: - ViewState

struct LanguagePickerViewState {
    var languages: LanguagePickerLanguagesState = .loading
}

// MARK: - ViewModel

@MainActor
final class LanguagePickerViewModel: ObservableObject {

    @Published var viewState = LanguagePickerViewState()

    private let center = AppLanguageCenter.shared

    func load() {
        viewState.languages = .data(LanguageOption.all())
    }

    /// Switches Key Brain (and its keyboard) to this language at once.
    func select(_ option: LanguageOption) {
        center.choose(option.code)
        load()
    }
}
