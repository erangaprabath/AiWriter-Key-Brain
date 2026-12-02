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

    static func rows(for layer: KeyboardLayer, showsGlobe: Bool) -> [KeyboardRow] {
        switch layer {
        case .letters:
            return [
                KeyboardRow(id: 0, keys: chars("qwertyuiop")),
                KeyboardRow(id: 1, keys: chars("asdfghjkl"), inset: 0.5),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .shift, weight: 1.35)]
                            + chars("zxcvbnm")
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .numbers, showsGlobe: showsGlobe)
            ]
        case .numbers:
            return [
                KeyboardRow(id: 0, keys: chars("1234567890")),
                KeyboardRow(id: 1, keys: chars("-/:;()$&@\"")),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .layer(.symbols), weight: 1.35)]
                            + chars(".,?!'", weight: 1.4)
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .letters, showsGlobe: showsGlobe)
            ]
        case .symbols:
            return [
                KeyboardRow(id: 0, keys: chars("[]{}#%^*+=")),
                KeyboardRow(id: 1, keys: chars("_\\|~<>€£¥•")),
                KeyboardRow(id: 2, keys: [KeyboardKey(kind: .layer(.numbers), weight: 1.35)]
                            + chars(".,?!'", weight: 1.4)
                            + [KeyboardKey(kind: .delete, weight: 1.35)]),
                bottomRow(switchTo: .letters, showsGlobe: showsGlobe)
            ]
        }
    }

    private static func chars(_ string: String, weight: Double = 1) -> [KeyboardKey] {
        string.map { KeyboardKey(kind: .character(String($0)), weight: weight) }
    }

    private static func bottomRow(switchTo layer: KeyboardLayer, showsGlobe: Bool) -> KeyboardRow {
        // Like Apple's: 123, emoji (and 🌐 when iOS doesn't show its own), space, return.
        var keys = [KeyboardKey(kind: .layer(layer), weight: 1.25), KeyboardKey(kind: .emoji, weight: 1.25)]
        if showsGlobe { keys.append(KeyboardKey(kind: .globe, weight: 1.25)) }
        keys.append(KeyboardKey(kind: .space, weight: showsGlobe ? 3.75 : 5))
        keys.append(KeyboardKey(kind: .returnKey, weight: 2.5))
        return KeyboardRow(id: 3, keys: keys)
    }
}
