//
//  KeyboardInputLanguage.swift
//  AiWriter — Core/Domain/Models
//
//  Languages the Key Brain keyboard types itself, so people don't switch to
//  another keyboard for them. English is always there; Sinhala, Tamil,
//  Hindi, Marathi, Nepali and French are turned on in Settings, and then a
//  key beside 123 cycles through them. Hindi, Marathi and Nepali share the
//  Devanagari script, one phonetic engine and the InScript keys. (Added one
//  at a time: Bengali, Malayalam and Arabic could come next.)
//

import Foundation

enum KeyboardInputLanguage: String, CaseIterable, Identifiable, Sendable {
    case english
    case sinhala
    case tamil
    case hindi
    case marathi
    case nepali
    case french

    var id: String { rawValue }

    /// Written in its own script (Sinhala, Tamil): typed phonetically or on
    /// its own keys, with no capitals. False for the Latin-letter languages
    /// (English, French), which type letters as they are.
    var hasOwnScript: Bool {
        switch self {
        case .english, .french: return false
        case .sinhala, .tamil, .hindi, .marathi, .nepali: return true
        }
    }

    /// Written in Devanagari (Hindi, Marathi, Nepali).
    var devanagari: DevanagariLanguage? {
        switch self {
        case .hindi: return .hindi
        case .marathi: return .marathi
        case .nepali: return .nepali
        case .english, .sinhala, .tamil, .french: return nil
        }
    }

    /// The language code, for its name in the interface language.
    var code: String {
        switch self {
        case .english: return "en"
        case .sinhala: return "si"
        case .tamil: return "ta"
        case .hindi: return "hi"
        case .marathi: return "mr"
        case .nepali: return "ne"
        case .french: return "fr"
        }
    }

    /// Its name in the interface language ("Tamil", "Tamoul"…).
    var displayName: String { Language(code: code, name: "", flag: "").displayName }

    /// The ways to type it, default first (none for English). Ids are the
    /// raw values saved in settings.
    var styleOptions: [KeyboardTypingStyleOption] {
        switch self {
        case .english: return []
        case .sinhala: return SinhalaKeyboardStyle.allCases.map { KeyboardTypingStyleOption(id: $0.rawValue, title: $0.title, subtitle: $0.subtitle) }
        case .tamil: return TamilKeyboardStyle.allCases.map { KeyboardTypingStyleOption(id: $0.rawValue, title: $0.title, subtitle: $0.subtitle) }
        case .hindi, .marathi, .nepali:
            guard let script = devanagari else { return [] }
            return DevanagariKeyboardStyle.allCases.map { KeyboardTypingStyleOption(id: $0.rawValue, title: $0.title(for: script), subtitle: $0.subtitle(for: script)) }
        case .french: return FrenchKeyboardStyle.allCases.map { KeyboardTypingStyleOption(id: $0.rawValue, title: $0.title, subtitle: $0.subtitle) }
        }
    }

    /// On the language key (in its own script, like Apple's keyboards).
    var keyLabel: String {
        switch self {
        case .english: return "EN"
        case .sinhala: return "සිං"
        case .tamil: return "த"
        case .hindi: return "हि"
        case .marathi: return "म"
        case .nepali: return "ने"
        case .french: return "FR"
        }
    }

    /// On the space bar while it's the one typing, in its own script.
    var nativeName: String {
        switch self {
        case .english: return "English"
        case .sinhala: return "සිංහල"
        case .tamil: return "தமிழ்"
        case .hindi: return "हिंदी"
        case .marathi: return "मराठी"
        case .nepali: return "नेपाली"
        case .french: return "Français"
        }
    }
}

/// How Tamil is typed on the keyboard.
enum TamilKeyboardStyle: String, CaseIterable, Identifiable, Sendable {
    /// English letters turn into Tamil as you type: vaNakkam → வணக்கம்.
    case phonetic
    /// Tamil letters on the keys, in the standard Tamil99 layout.
    case tamil99

    var id: String { rawValue }

    var title: String {
        switch self {
        case .phonetic: return SinhalaKeyboardStyle.phonetic.title
        case .tamil99:  return String(localized: "Tamil keys", comment: "Tamil typing style: Tamil letters on the keys (the Tamil99 layout)")
        }
    }

    var subtitle: String {
        switch self {
        case .phonetic: return String(localized: "Type with English letters: vaNakkam → வணக்கம்", comment: "Explains the Phonetic Tamil typing style; keep vaNakkam → வணக்கம் as is")
        case .tamil99:  return String(localized: "Tamil99 layout, the standard for Tamil keyboards", comment: "Explains the Tamil keys typing style; Tamil99 is the name of the standard Tamil layout")
        }
    }
}

/// The languages written in Devanagari, which share one phonetic engine
/// and the InScript keys.
enum DevanagariLanguage: String, CaseIterable, Sendable {
    case hindi, marathi, nepali
}

/// How Hindi, Marathi or Nepali is typed on the keyboard. The raw values
/// are saved in settings.
enum DevanagariKeyboardStyle: String, CaseIterable, Identifiable, Sendable {
    /// English letters turn into the language as you type: namaste → नमस्ते.
    case phonetic
    /// Devanagari letters on the keys, in the standard InScript layout.
    case inscript

    var id: String { rawValue }

    func title(for language: DevanagariLanguage) -> String {
        switch (self, language) {
        case (.phonetic, _): return SinhalaKeyboardStyle.phonetic.title
        case (.inscript, .hindi): return String(localized: "Hindi keys", comment: "Hindi typing style: Hindi letters on the keys (the InScript layout)")
        case (.inscript, .marathi): return String(localized: "Marathi keys", comment: "Marathi typing style: Marathi letters on the keys (the InScript layout)")
        case (.inscript, .nepali): return String(localized: "Nepali keys", comment: "Nepali typing style: Nepali letters on the keys (the InScript layout)")
        }
    }

    func subtitle(for language: DevanagariLanguage) -> String {
        switch (self, language) {
        case (.phonetic, .hindi): return String(localized: "Type with English letters: namaste → नमस्ते", comment: "Explains the Phonetic Hindi typing style; keep namaste → नमस्ते as is")
        case (.phonetic, .marathi): return String(localized: "Type with English letters: namaskar → नमस्कार", comment: "Explains the Phonetic Marathi typing style; keep namaskar → नमस्कार as is")
        case (.phonetic, .nepali): return String(localized: "Type with English letters: kasto → कस्तो", comment: "Explains the Phonetic Nepali typing style; keep kasto → कस्तो as is")
        case (.inscript, .hindi): return String(localized: "InScript layout, the standard for Hindi keyboards", comment: "Explains the Hindi keys typing style; InScript is the name of the standard Hindi layout")
        case (.inscript, .marathi): return String(localized: "InScript layout, the standard for Marathi keyboards", comment: "Explains the Marathi keys typing style; InScript is the name of the standard Marathi layout")
        case (.inscript, .nepali): return String(localized: "InScript layout for Devanagari, with ँ on the main keys", comment: "Explains the Nepali keys typing style; InScript is the name of a standard Devanagari layout; keep ँ as is")
        }
    }
}

/// How French is typed on the keyboard. Either way, holding a letter shows
/// its accents (e → é è ê ë).
enum FrenchKeyboardStyle: String, CaseIterable, Identifiable, Sendable {
    /// The French layout (France, Belgium): A Z E R T Y on the top row.
    case azerty
    /// The same keys as English, as in Canada.
    case qwerty

    var id: String { rawValue }

    var title: String {
        switch self {
        case .azerty: return String(localized: "AZERTY", comment: "French typing style: the French AZERTY layout; keep AZERTY as is")
        case .qwerty: return String(localized: "QWERTY", comment: "French typing style: the same keys as English (QWERTY); keep QWERTY as is")
        }
    }

    var subtitle: String {
        switch self {
        case .azerty: return String(localized: "The French layout. Hold a letter for accents: é è à ç", comment: "Explains the AZERTY French typing style; keep é è à ç as is")
        case .qwerty: return String(localized: "The same keys as English, as in Canada. Hold a letter for accents", comment: "Explains the QWERTY French typing style")
        }
    }
}

/// One way to type a language (Phonetic, or its own letters on the keys).
struct KeyboardTypingStyleOption: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let subtitle: String
}

/// How Sinhala is typed on the keyboard.
enum SinhalaKeyboardStyle: String, CaseIterable, Identifiable, Sendable {
    /// English letters turn into Sinhala as you type: amma → අම්මා.
    case phonetic
    /// Sinhala letters on the keys, in the standard Wijesekara layout.
    case wijesekara

    var id: String { rawValue }

    var title: String {
        switch self {
        case .phonetic:   return String(localized: "Phonetic", comment: "Sinhala typing style: type Sinhala with English letters (amma becomes අම්මා)")
        case .wijesekara: return String(localized: "Sinhala keys", comment: "Sinhala typing style: Sinhala letters on the keys (the Wijesekara layout)")
        }
    }

    var subtitle: String {
        switch self {
        case .phonetic:   return String(localized: "Type with English letters: amma → අම්මා", comment: "Explains the Phonetic Sinhala typing style; keep amma → අම්මා as is")
        case .wijesekara: return String(localized: "Wijesekara layout, like a Sinhala typewriter", comment: "Explains the Sinhala keys typing style; Wijesekara is the name of the standard Sinhala layout")
        }
    }
}
