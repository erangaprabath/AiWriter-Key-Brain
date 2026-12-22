//
//  Language.swift
//  AiWriter — Core/Domain/Models
//
//  Target languages for the Translate tool.
//

import Foundation

struct Language: Identifiable, Hashable, Sendable {
    let code: String
    /// English name. Sent to the AI in the Translate prompt (see
    /// RefinePrompts), so it stays in English. Show `displayName` instead.
    let name: String
    let flag: String

    var id: String { code }

    /// The language's name in the user's language, for the screen only.
    var displayName: String {
        switch code {
        case "en": return String(localized: "English", comment: "Language name in the Translate list")
        case "ar": return String(localized: "Arabic", comment: "Language name in the Translate list")
        case "ru": return String(localized: "Russian", comment: "Language name in the Translate list")
        case "zh": return String(localized: "Chinese", comment: "Language name in the Translate list")
        case "es": return String(localized: "Spanish", comment: "Language name in the Translate list")
        case "fr": return String(localized: "French", comment: "Language name in the Translate list")
        case "de": return String(localized: "German", comment: "Language name in the Translate list")
        case "it": return String(localized: "Italian", comment: "Language name in the Translate list")
        case "pt": return String(localized: "Portuguese", comment: "Language name in the Translate list")
        case "nl": return String(localized: "Dutch", comment: "Language name in the Translate list")
        case "hi": return String(localized: "Hindi", comment: "Language name in the Translate list")
        case "bn": return String(localized: "Bengali", comment: "Language name in the Translate list")
        case "ta": return String(localized: "Tamil", comment: "Language name in the Translate list")
        case "si": return String(localized: "Sinhala", comment: "Language name in the Translate list")
        case "ja": return String(localized: "Japanese", comment: "Language name in the Translate list")
        case "ko": return String(localized: "Korean", comment: "Language name in the Translate list")
        case "th": return String(localized: "Thai", comment: "Language name in the Translate list")
        case "vi": return String(localized: "Vietnamese", comment: "Language name in the Translate list")
        case "id": return String(localized: "Indonesian", comment: "Language name in the Translate list")
        case "ms": return String(localized: "Malay", comment: "Language name in the Translate list")
        case "tr": return String(localized: "Turkish", comment: "Language name in the Translate list")
        case "pl": return String(localized: "Polish", comment: "Language name in the Translate list")
        case "uk": return String(localized: "Ukrainian", comment: "Language name in the Translate list")
        case "sv": return String(localized: "Swedish", comment: "Language name in the Translate list")
        case "no": return String(localized: "Norwegian", comment: "Language name in the Translate list")
        case "da": return String(localized: "Danish", comment: "Language name in the Translate list")
        case "fi": return String(localized: "Finnish", comment: "Language name in the Translate list")
        case "el": return String(localized: "Greek", comment: "Language name in the Translate list")
        case "he": return String(localized: "Hebrew", comment: "Language name in the Translate list")
        case "fa": return String(localized: "Persian", comment: "Language name in the Translate list")
        case "ur": return String(localized: "Urdu", comment: "Language name in the Translate list")
        case "ml": return String(localized: "Malayalam", comment: "Language name in the Translate list")
        case "ne": return String(localized: "Nepali", comment: "Language name in the Translate list")
        case "mr": return String(localized: "Marathi", comment: "Language name in the Translate list")
        default:   return name
        }
    }

    static let english   = Language(code: "en", name: "English",    flag: "🇬🇧")
    static let arabic    = Language(code: "ar", name: "Arabic",     flag: "🇦🇪")
    static let russian   = Language(code: "ru", name: "Russian",    flag: "🇷🇺")
    static let chinese   = Language(code: "zh", name: "Chinese",    flag: "🇨🇳")

    /// Flags shown inline in the "Translate to" row.
    static let quick: [Language] = [english, arabic, russian, chinese]

    /// Full list opened from "More".
    static let all: [Language] = [
        english, arabic, russian, chinese,
        Language(code: "es", name: "Spanish",    flag: "🇪🇸"),
        Language(code: "fr", name: "French",     flag: "🇫🇷"),
        Language(code: "de", name: "German",     flag: "🇩🇪"),
        Language(code: "it", name: "Italian",    flag: "🇮🇹"),
        Language(code: "pt", name: "Portuguese", flag: "🇵🇹"),
        Language(code: "nl", name: "Dutch",      flag: "🇳🇱"),
        Language(code: "hi", name: "Hindi",      flag: "🇮🇳"),
        Language(code: "bn", name: "Bengali",    flag: "🇧🇩"),
        Language(code: "ta", name: "Tamil",      flag: "🇮🇳"),
        Language(code: "si", name: "Sinhala",    flag: "🇱🇰"),
        Language(code: "ja", name: "Japanese",   flag: "🇯🇵"),
        Language(code: "ko", name: "Korean",     flag: "🇰🇷"),
        Language(code: "th", name: "Thai",       flag: "🇹🇭"),
        Language(code: "vi", name: "Vietnamese", flag: "🇻🇳"),
        Language(code: "id", name: "Indonesian", flag: "🇮🇩"),
        Language(code: "ms", name: "Malay",      flag: "🇲🇾"),
        Language(code: "tr", name: "Turkish",    flag: "🇹🇷"),
        Language(code: "pl", name: "Polish",     flag: "🇵🇱"),
        Language(code: "uk", name: "Ukrainian",  flag: "🇺🇦"),
        Language(code: "sv", name: "Swedish",    flag: "🇸🇪"),
        Language(code: "no", name: "Norwegian",  flag: "🇳🇴"),
        Language(code: "da", name: "Danish",     flag: "🇩🇰"),
        Language(code: "fi", name: "Finnish",    flag: "🇫🇮"),
        Language(code: "el", name: "Greek",      flag: "🇬🇷"),
        Language(code: "he", name: "Hebrew",     flag: "🇮🇱"),
        Language(code: "fa", name: "Persian",    flag: "🇮🇷"),
        Language(code: "ur", name: "Urdu",       flag: "🇵🇰"),
        Language(code: "ml", name: "Malayalam",  flag: "🇮🇳"),
        Language(code: "ne", name: "Nepali",     flag: "🇳🇵")
    ]

    static func with(code: String?) -> Language? { all.first { $0.code == code } }

    /// The language's name in itself ("සිංහල"), for a second line.
    var nativeName: String? {
        Locale(identifier: code).localizedString(forLanguageCode: code).map { $0.prefix(1).uppercased() + $0.dropFirst() }
    }

    /// Translate-into choices, the languages Key Brain's people type most first.
    static var translateChoices: [Language] {
        let first = ["si", "ta", "hi", "ur", "bn", "ml", "ne", "ar", "ja", "es", "fr", "en"]
        let top = first.compactMap(with(code:))
        return top + all.filter { !first.contains($0.code) }
    }
}
