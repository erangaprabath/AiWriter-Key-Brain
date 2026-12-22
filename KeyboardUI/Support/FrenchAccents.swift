//
//  FrenchAccents.swift
//  KeyboardUI (shared)
//
//  The accents French needs, shown when a letter is held (like iOS's own
//  keyboard): e → é è ê ë. The letter itself comes first, so letting go
//  without sliding still types it.
//

import Foundation

enum FrenchAccents {
    /// Keyed by the key's lowercase letter; most used first after the letter.
    static let byKey: [String: [String]] = [
        "e": ["e", "é", "è", "ê", "ë"],
        "a": ["a", "à", "â", "æ"],
        "c": ["c", "ç"],
        "u": ["u", "ù", "û", "ü"],
        "i": ["i", "î", "ï"],
        "o": ["o", "ô", "œ"],
        "y": ["y", "ÿ"],
        // French quotes and the curly apostrophe (l’école).
        "'": ["'", "’", "«", "»"],
    ]
}
