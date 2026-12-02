//
//  AppLanguageCenter.swift
//  AiWriter — Services
//
//  Publishes Key Brain's interface language so SwiftUI redraws the app in a
//  newly picked language at once (see AppLanguage in Core).
//

import SwiftUI
import Combine

final class AppLanguageCenter: ObservableObject {

    static let shared = AppLanguageCenter()

    /// The language in use, e.g. "si".
    @Published private(set) var code: String = AppLanguage.code

    var locale: Locale { Locale(identifier: code) }
    var layoutDirection: LayoutDirection { AppLanguage.isRightToLeft(code) ? .rightToLeft : .leftToRight }

    /// Picks a language for Key Brain only; nil follows the iPhone again.
    func choose(_ newCode: String?) {
        AppLanguage.choose(newCode)
        code = AppLanguage.code
    }
}
