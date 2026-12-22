//
//  KeyboardLayout.swift
//  KeyboardUI (shared)
//
//  The typing keyboard's keys: letters, numbers and symbols layers in the
//  standard iOS arrangement. Widths are relative weights; the view turns them
//  into points so each row fills the keyboard exactly.
//

import Foundation

enum KeyboardLayer: Equatable {
    case letters, numbers, symbols
}

enum ShiftState: Equatable {
    case off, once, locked
}

enum KeyKind: Hashable {
    case character(String)
    case shift
    case delete
    case layer(KeyboardLayer)
    case globe
    /// Opens the emoji panel.
    case emoji
    case space
    case returnKey
    /// Switches the typing language (English → Sinhala → Tamil → Hindi → French); shows the current one.
    case language(String)
}

/// Which letters are on the keys.
enum KeyboardLetters: Equatable {
    /// QWERTY (English, and phonetic Sinhala typed with English letters).
    case english
    /// Sinhala letters in the Wijesekara layout.
    case sinhalaKeys
    /// Tamil letters in the Tamil99 layout.
    case tamilKeys
    /// Hindi, Marathi or Nepali letters in the InScript layout.
    case devanagariKeys(DevanagariLanguage)
    /// The French AZERTY layout.
    case azerty

    /// The language's own letters on the keys (rows, and with shift).
    var nativeRows: (rows: [[String]], shifted: [[String]])? {
        switch self {
        case .english, .azerty: return nil
        case .sinhalaKeys: return (SinhalaWijesekara.rows, SinhalaWijesekara.shiftedRows)
        case .tamilKeys: return (TamilKeys.rows, TamilKeys.shiftedRows)
        case .devanagariKeys(let language): return (DevanagariKeys.rows(for: language), DevanagariKeys.shiftedRows)
        }
    }
}

struct KeyboardKey: Identifiable, Hashable {
    let kind: KeyKind
    /// Width relative to a letter key.
    var weight: Double = 1

    var id: String {
        switch kind {
        case .character(let c): return "char-\(c)"
        case .shift: return "shift"
        case .delete: return "delete"
        case .layer(let l): return "layer-\(l)"
        case .globe: return "globe"
        case .emoji: return "emoji"
        case .space: return "space"
        case .returnKey: return "return"
        case .language: return "language"
        }
    }

    var isFunction: Bool {
        if case .character = kind { return false }
        if case .space = kind { return false }
        return true
    }
}

struct KeyboardRow: Identifiable {
    let id: Int
    let keys: [KeyboardKey]
    /// Empty space on each side, in key weights (the home row's half-key inset).
    var inset: Double = 0
}

enum KeyboardLayout {

    /// `languageKey` is the current language's label when there's more than
    /// one to switch between; `shifted` picks the Sinhala keys' second letters.
    static func rows(for layer: KeyboardLayer, showsGlobe: Bool, letters: KeyboardLetters = .english,
                     shifted: Bool = false, languageKey: String? = nil) -> [KeyboardRow] {
        switch layer {
        case .letters where letters.nativeRows != nil:
            let native = letters.nativeRows!
            let rows = shifted ? native.shifted : native.rows
            return [
                KeyboardRow(id: 0, keys: keys(rows[0])),
                KeyboardRow(id: 1, keys: keys(rows[1])),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .shift, weight: 1.35)]
                            + keys(rows[2])
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .numbers, showsGlobe: showsGlobe, languageKey: languageKey)
            ]
        case .letters where letters == .azerty:
            // Like iOS's French keyboard: an apostrophe key for l', j', c'.
            return [
                KeyboardRow(id: 0, keys: chars("azertyuiop")),
                KeyboardRow(id: 1, keys: chars("qsdfghjklm")),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .shift, weight: 1.35)]
                            + chars("wxcvbn'")
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .numbers, showsGlobe: showsGlobe, languageKey: languageKey)
            ]
        case .letters:
            return [
                KeyboardRow(id: 0, keys: chars("qwertyuiop")),
                KeyboardRow(id: 1, keys: chars("asdfghjkl"), inset: 0.5),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .shift, weight: 1.35)]
                            + chars("zxcvbnm")
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .numbers, showsGlobe: showsGlobe, languageKey: languageKey)
            ]
        case .numbers:
            return [
                KeyboardRow(id: 0, keys: chars("1234567890")),
                KeyboardRow(id: 1, keys: chars("-/:;()$&@\"")),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .layer(.symbols), weight: 1.35)]
                            + chars(".,?!'", weight: 1.4)
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .letters, showsGlobe: showsGlobe, languageKey: languageKey)
            ]
        case .symbols:
            return [
                KeyboardRow(id: 0, keys: chars("[]{}#%^*+=")),
                KeyboardRow(id: 1, keys: chars("_\\|~<>€£¥•")),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .layer(.numbers), weight: 1.35)]
                            + chars(".,?!'", weight: 1.4)
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .letters, showsGlobe: showsGlobe, languageKey: languageKey)
            ]
        }
    }

    private static func chars(_ string: String, weight: Double = 1) -> [KeyboardKey] {
        string.map { KeyboardKey(kind: .character(String($0)), weight: weight) }
    }

    private static func keys(_ letters: [String]) -> [KeyboardKey] {
        letters.map { KeyboardKey(kind: .character($0)) }
    }

    private static func bottomRow(switchTo layer: KeyboardLayer, showsGlobe: Bool, languageKey: String?) -> KeyboardRow {
        // Like Apple's: 123, (language,) emoji (and 🌐 when iOS doesn't show
        // its own), space, return.
        var keys = [KeyboardKey(kind: .layer(layer), weight: 1.25)]
        if let languageKey { keys.append(KeyboardKey(kind: .language(languageKey), weight: 1.25)) }
        keys.append(KeyboardKey(kind: .emoji, weight: 1.25))
        if showsGlobe { keys.append(KeyboardKey(kind: .globe, weight: 1.25)) }
        let extra = (showsGlobe ? 1.25 : 0) + (languageKey != nil ? 1.25 : 0)
        keys.append(KeyboardKey(kind: .space, weight: 5 - extra))
        keys.append(KeyboardKey(kind: .returnKey, weight: 2.5))
        return KeyboardRow(id: 3, keys: keys)
    }
}
