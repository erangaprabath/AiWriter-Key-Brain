//
//  LetterModel.swift
//  KeyboardUI (shared)
//
//  How likely each letter is to come next, from the one or two letters typed
//  before it in the same word, like iOS's hidden key sizing: after "th", a tap
//  between e and r types e. Tables are built by
//  Scripts/letter_model/build_letter_model.py (LetterModelData.swift), one per
//  way of typing: English, romanized languages + English, Spanish, French.
//

import Foundation

final class LetterModel {
    /// (before-last, last, next) → round(-ln P × 20); 0 = word start, 1…26 = a…z.
    private let table: [UInt8]

    private init?(base64: String) {
        guard let data = Data(base64Encoded: base64), data.count == 27 * 27 * 26 else { return nil }
        table = [UInt8](data)
    }

    /// ln P(letter | the word so far), or nil when `letter` isn't a–z.
    func logProbability(of letter: String, context: (Int, Int)) -> Double? {
        guard let next = Self.index(of: letter) else { return nil }
        return -Double(table[(context.0 * 27 + context.1) * 26 + (next - 1)]) / 20
    }

    /// The last two letters of the word being typed (0 = start of the word).
    static func context(from text: String) -> (Int, Int) {
        var letters: [Int] = []
        for character in text.reversed().prefix(2) {
            guard let index = index(of: String(character)) else { break }
            letters.insert(index, at: 0)
        }
        while letters.count < 2 { letters.insert(0, at: 0) }
        return (letters[0], letters[1])
    }

    private static func index(of letter: String) -> Int? {
        guard let scalar = letter.lowercased().unicodeScalars.first, letter.unicodeScalars.count == 1,
              scalar.value >= 97, scalar.value <= 122 else { return nil }
        return Int(scalar.value) - 96
    }

    // Decoded once, the first time they're needed.
    private static let english = LetterModel(base64: LetterModelData.english)
    private static let mixed = LetterModel(base64: LetterModelData.mixed)
    private static let spanish = LetterModel(base64: LetterModelData.spanish)
    private static let french = LetterModel(base64: LetterModelData.french)

    /// The table for how this person types (from onboarding).
    static func forTyping(_ language: TypingLanguage?) -> LetterModel? {
        switch language {
        case .english: return english
        case .spanish: return spanish
        case .french: return french
        default: return mixed   // romanized languages (Singlish, Hinglish…) and English
        }
    }
}
