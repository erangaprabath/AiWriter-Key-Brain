//
//  DevanagariKeys.swift
//  KeyboardUI — Support
//
//  Hindi, Marathi and Nepali letters on the keys, in the InScript layout
//  (the standard for Devanagari keyboards): vowel signs on the left,
//  consonants on the right, the same as on a computer. Shift gives the
//  independent vowels and the aspirated letters (ब → भ, क → ख).
//  The bottom row fits a phone: ं म न व ल स य ृ, then the language's own
//  last key: the nukta ़ for Hindi (ड + ़ → ड़), ळ for Marathi, ँ for Nepali
//  (आउँछु). With shift ँ ण ञ श ष ः क्ष ज्ञ ।
//  A vowel sign typed where there's no consonant to take it becomes the
//  vowel itself (ि → इ), so a word can start with any vowel key.
//

import Foundation

enum DevanagariKeys {

    static func rows(for language: DevanagariLanguage) -> [[String]] {
        let last: String
        switch language {
        case .hindi: last = "़"
        case .marathi: last = "ळ"
        case .nepali: last = "ँ"
        }
        return [
            ["ौ", "ै", "ा", "ी", "ू", "ब", "ह", "ग", "द", "ज", "ड"],
            ["ो", "े", "्", "ि", "ु", "प", "र", "क", "त", "च", "ट"],
            ["ं", "म", "न", "व", "ल", "स", "य", "ृ", last],
        ]
    }

    static let shiftedRows: [[String]] = [
        ["औ", "ऐ", "आ", "ई", "ऊ", "भ", "ङ", "घ", "ध", "झ", "ढ"],
        ["ओ", "ए", "अ", "इ", "उ", "फ", "ऋ", "ख", "थ", "छ", "ठ"],
        ["ँ", "ण", "ञ", "श", "ष", "ः", "क्ष", "ज्ञ", "।"],
    ]

    /// Each vowel sign and the vowel it stands for.
    private static let vowelForSign: [String: String] = [
        "ा": "आ", "ि": "इ", "ी": "ई", "ु": "उ", "ू": "ऊ", "ृ": "ऋ",
        "े": "ए", "ै": "ऐ", "ो": "ओ", "ौ": "औ",
    ]

    /// A Devanagari consonant (with or without a nukta).
    static func isConsonant(_ scalar: Unicode.Scalar) -> Bool {
        (0x0915...0x0939).contains(scalar.value) || (0x0958...0x095F).contains(scalar.value)
            || scalar.value == 0x093C
    }

    /// What one key types, given the text before the cursor.
    static func edit(for key: String, before context: String) -> SinhalaEdit {
        if let vowel = vowelForSign[key],
           !(context.unicodeScalars.last.map(isConsonant) ?? false) {
            return SinhalaEdit(insert: vowel)
        }
        return SinhalaEdit(insert: key)
    }
}
