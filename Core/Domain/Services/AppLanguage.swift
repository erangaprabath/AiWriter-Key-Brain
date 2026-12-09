//
//  AppLanguage.swift
//  AiWriter — Core/Domain/Services
//
//  The language Key Brain's interface is shown in, for the app and the
//  keyboard.
//
//  By default it follows the iPhone (the best of the app's translations for
//  the iPhone's language list). People can also pick a language for Key Brain
//  only, from onboarding or Settings, without changing their iPhone. That
//  choice:
//    • switches the app at once (strings are resolved through `code`, see the
//      `String(localized:)` override below, and RootView sets the SwiftUI locale);
//    • is saved as the app's own "AppleLanguages", so iOS also uses it on the
//      next launch, the same place iOS Settings › Key Brain › Language writes;
//    • is copied into the App Group so the keyboard extension follows it.
//

import Foundation

enum AppLanguage {

    /// Every language Key Brain is translated into. More are prepared in
    /// Localization/tr/ (import them with Localization/merge_all.sh, then add
    /// their codes here and to the project's knownRegions).
    static let supported = ["en", "ar", "es", "fr", "ja", "pt-BR"]

    // MARK: - Current language (safe from any thread)

    nonisolated private static let lock = NSLock()
    nonisolated(unsafe) private static var current = "en"

    /// The language in use right now, e.g. "si".
    nonisolated static var code: String {
        lock.lock(); defer { lock.unlock() }
        return current
    }

    nonisolated static var locale: Locale { Locale(identifier: code) }

    nonisolated static var isRightToLeft: Bool { isRightToLeft(code) }

    nonisolated static func isRightToLeft(_ code: String) -> Bool {
        Locale.Language(identifier: code).characterDirection == .rightToLeft
    }

    // MARK: - Choice

    /// The person's own pick for Key Brain, or nil for "Same as iPhone".
    static var choice: String? {
        AppSettingsStore.shared.appLanguage.map { best(for: [$0]) }
    }

    /// The translation iOS would pick from the iPhone's language list.
    static var systemCode: String { best(for: deviceLanguages) }

    /// App launch. Takes a language picked in iOS Settings › Key Brain ›
    /// Language (or in Key Brain earlier) and shares it with the keyboard.
    static func startInApp() {
        let picked = (UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "")?["AppleLanguages"]
                      as? [String])?.first
        AppSettingsStore.shared.appLanguage = picked.map { best(for: [$0]) }
        refresh()
    }

    /// Re-reads the choice (the keyboard calls this each time it appears).
    static func refresh() {
        let newCode = choice ?? systemCode
        lock.lock(); current = newCode; lock.unlock()
    }

    /// Picks a language for Key Brain only; nil goes back to the iPhone's.
    static func choose(_ code: String?) {
        AppSettingsStore.shared.appLanguage = code
        if let code {
            UserDefaults.standard.set([code], forKey: "AppleLanguages")
        } else {
            UserDefaults.standard.removeObject(forKey: "AppleLanguages")
        }
        refresh()
    }

    // MARK: - Names

    /// A language's name in that language, e.g. "සිංහල", "Español".
    static func nativeName(_ code: String) -> String {
        switch code {
        case "id": return "Bahasa Indonesia"
        case "pt-BR": return "Português (Brasil)"
        default: return capitalizedFirst(Locale(identifier: code).localizedString(forIdentifier: code) ?? code, code)
        }
    }

    /// A language's name in the current interface language, e.g. "Sinhala".
    static func localizedName(_ code: String) -> String {
        capitalizedFirst(locale.localizedString(forIdentifier: code) ?? code, self.code)
    }

    // MARK: - Helpers

    /// The iPhone's own languages, not the app's override.
    private static var deviceLanguages: [String] {
        (UserDefaults.standard.persistentDomain(forName: UserDefaults.globalDomain)?["AppleLanguages"] as? [String])
            ?? Locale.preferredLanguages
    }

    private static func best(for preferences: [String]) -> String {
        Bundle.preferredLocalizations(from: supported, forPreferences: preferences).first ?? "en"
    }

    private static func capitalizedFirst(_ name: String, _ code: String) -> String {
        guard let first = name.first else { return name }
        return String(first).uppercased(with: Locale(identifier: code)) + name.dropFirst()
    }
}

// MARK: - Strings in the chosen language

extension String {
    /// Shadows Foundation's `String(localized:)` for this module so every
    /// string follows Key Brain's own language choice at once, not only the
    /// language the process started with. Xcode still extracts these strings.
    nonisolated init(localized key: String.LocalizationValue, comment: StaticString? = nil) {
        self = String(localized: LocalizedStringResource(key, locale: AppLanguage.locale, comment: comment))
    }
}
