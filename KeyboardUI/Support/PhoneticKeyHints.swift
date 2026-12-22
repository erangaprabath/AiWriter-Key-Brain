//
//  PhoneticKeyHints.swift
//  KeyboardUI — Support
//
//  What each English key types in phonetic Sinhala or Tamil, for the small
//  hint in the key's corner. The letter on its own, as the engine renders
//  it, without the ් / ் it gets at the end of a word (k → ක, not ක්).
//

import Foundation

enum PhoneticKeyHints {

    private static var cache: [String: [String: String]] = [:]

    static func hints(for language: KeyboardInputLanguage, shifted: Bool) -> [String: String] {
        let cacheKey = "\(language.rawValue)-\(shifted)"
        if let cached = cache[cacheKey] { return cached }
        var hints: [String: String] = [:]
        for scalar in "abcdefghijklmnopqrstuvwxyz".unicodeScalars {
            let key = String(scalar)
            let typed = shifted ? key.uppercased() : key
            let rendered: String
            switch language {
            case .english, .french: return [:]
            case .sinhala: rendered = SinhalaPhonetic.render(typed)
            case .tamil: rendered = TamilPhonetic.render(typed)
            case .hindi, .marathi, .nepali:
                guard let script = language.devanagari else { return [:] }
                rendered = DevanagariPhonetic.render(typed, language: script)
            }
            var scalars = String.UnicodeScalarView(rendered.unicodeScalars)
            if let last = scalars.last, last == "\u{0DCA}" || last == "\u{0BCD}" || last == "\u{094D}" { scalars.removeLast() }
            let hint = String(scalars)
            if !hint.isEmpty, hint != typed { hints[key] = hint }
        }
        cache[cacheKey] = hints
        return hints
    }
}
