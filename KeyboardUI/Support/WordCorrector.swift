//
//  WordCorrector.swift
//  KeyboardUI (shared)
//
//  Autocorrect for a word just finished (space or punctuation), like iOS's.
//  Fast typing drops or swaps a letter ("yanwa", "kohomda", "teh"); this puts
//  it back.
//
//  An English dictionary can't do it for people who type their language in
//  English letters: it would "fix" heta → hate, hari → hair, hondai → Honda.
//  So corrections come only from words that are known to be meant:
//  • the user's own words (LearnedWords), typed often enough to trust;
//  • for Singlish typing, a list of common Singlish words (SinglishWords);
//  • for English typing only, iOS's spelling dictionary.
//  And only one slip away: a missing letter, an extra letter, two letters
//  swapped, or a key next to the right one. "yanava" isn't turned into
//  "yanawa" (v isn't next to w): that's a spelling, not a slip.
//

import Foundation

@MainActor
struct WordCorrector {

    /// How the typed word differs from the word meant (most likely first).
    enum Slip: Int, Comparable {
        case missingLetter, swappedLetters, nearbyKey, extraLetter
        static func < (a: Slip, b: Slip) -> Bool { a.rawValue < b.rawValue }
    }

    /// A learned word must have been typed this often to be a correction,
    /// and much more often than what was typed (a typo typed once or twice
    /// mustn't block its own fix).
    static let trustedUses = 3

    /// How this person types (from onboarding): romanized (Singlish…) or not.
    let typing: TypingLanguage?
    let spelling: WordSuggestions
    /// Words put back with delete after a correction: never corrected again here.
    let kept: Set<String>
    /// The user's own words (a throwaway store in tests).
    var learned: LearnedWords = .shared

    /// iOS's English dictionary may correct only people who type English:
    /// it would turn romanized words (and Spanish or French) into English
    /// ones. Without an answer from onboarding it isn't used either: many
    /// who skip it type Singlish.
    private var usesEnglishDictionary: Bool { typing == .english }

    /// The word to put in place of `word`, or nil to leave it as typed.
    func correction(for word: String, after context: String = "") -> String? {
        let lower = word.lowercased()
        guard word.count >= 3, word.count <= 24,
              word.allSatisfy({ $0.isLetter || $0 == "'" }),
              word.unicodeScalars.allSatisfy(\.isASCII),
              !kept.contains(lower),
              !WordSuggestions.isChatShortForm(lower),
              !Self.isPartOfAddress(before: context),
              // Mixed capitals (iPhone, McDonald) are names: left alone.
              !word.dropFirst().contains(where: \.isUppercase) || word.allSatisfy(\.isUppercase)
        else { return nil }

        let typedUses = learned.uses(of: lower)
        if typedUses >= Self.trustedUses { return nil }               // their own word
        if typing == .sinhala, SinglishWords.all.contains(lower) { return nil }

        // Their own words and the Singlish list: one slip away.
        // Ranked by how often they type it, then the likelier slip, then
        // (for the Singlish list) the usual spelling before its variants.
        var best: (word: String, key: (Int, Int, Int))?
        var tied = false
        for (candidate, slip) in Self.slips(of: lower) {
            var score = 0
            let uses = learned.uses(of: candidate)
            if uses >= Self.trustedUses, uses >= 3 * max(typedUses, 1) { score = uses }
            var listRank = Int.max
            if typing == .sinhala, let rank = SinglishWords.rank[candidate] {
                score = max(score, 3)
                listRank = rank
            }
            guard score > 0 else { continue }
            let key = (score, -slip.rawValue, -listRank)
            if let current = best {
                if key > current.key {
                    best = (candidate, key); tied = false
                } else if key == current.key && candidate != current.word {
                    tied = true   // two of their own words, equally likely: leave it
                }
            } else {
                best = (candidate, key)
            }
        }

        if let best, !tied {
            // A real English word ("hair" for a Singlish typist) stays as typed.
            guard spelling.isMisspelled(word) else { return nil }
            return shape(learned.form(of: best.word) ?? best.word, like: word)
        }
        guard usesEnglishDictionary else { return nil }

        // English typing: iOS's best spelling fix, if it's one slip away.
        guard typedUses < 2, spelling.isMisspelled(word) else { return nil }
        let slips = Dictionary(Self.slips(of: lower).map { ($0.0, $0.1) }, uniquingKeysWith: min)
        guard let guess = spelling.spellingGuesses(for: word)
            .first(where: { slips[$0.lowercased()] != nil }) else { return nil }
        return shape(guess, like: word)
    }

    /// Every word one slip away from `word` (lowercase), with the kind of slip.
    static func slips(of word: String) -> [(String, Slip)] {
        let letters = Array(word)
        var result: [(String, Slip)] = []
        let alphabet = Array("abcdefghijklmnopqrstuvwxyz")
        // A letter missing: put one in anywhere.
        for index in 0...letters.count {
            for letter in alphabet {
                var next = letters; next.insert(letter, at: index)
                result.append((String(next), .missingLetter))
            }
        }
        // Two letters swapped.
        for index in 0..<max(0, letters.count - 1) where letters[index] != letters[index + 1] {
            var next = letters; next.swapAt(index, index + 1)
            result.append((String(next), .swappedLetters))
        }
        // The key next to the right one.
        for index in letters.indices {
            for letter in neighbours[letters[index]] ?? [] {
                var next = letters; next[index] = letter
                result.append((String(next), .nearbyKey))
            }
        }
        // One letter too many (a double tap, or two keys at once).
        if letters.count > 3 {
            for index in letters.indices {
                var next = letters; next.remove(at: index)
                result.append((String(next), .extraLetter))
            }
        }
        return result
    }

    /// Keys that touch each other on the QWERTY layout.
    private static let neighbours: [Character: [Character]] = {
        let rows = ["qwertyuiop", "asdfghjkl", "zxcvbnm"].map(Array.init)
        var map: [Character: [Character]] = [:]
        for (r, row) in rows.enumerated() {
            for (c, key) in row.enumerated() {
                var near: [Character] = []
                if c > 0 { near.append(row[c - 1]) }
                if c < row.count - 1 { near.append(row[c + 1]) }
                // The rows are offset by about half a key.
                func touching(_ other: [Character], _ low: Int, _ high: Int) -> [Character] {
                    let low = max(0, low), high = min(other.count - 1, high)
                    return low <= high ? Array(other[low...high]) : []
                }
                if r > 0 { near += touching(rows[r - 1], c, c + 1) }
                if r < rows.count - 1 { near += touching(rows[r + 1], c - 1, c) }
                map[key] = near.filter { $0 != key }
            }
        }
        return map
    }()

    /// Part of a web or email address, a hashtag or a handle: not a word.
    private static func isPartOfAddress(before context: String) -> Bool {
        let word = context.reversed().prefix { $0.isLetter || $0 == "'" }.count
        guard let before = context.dropLast(word).last else { return false }
        return "@/.#_:\\".contains(before) || before.isNumber
    }

    /// Capitalised like what was typed: "Yanwa" → "Yanawa", "TEH" → "THE".
    private func shape(_ word: String, like typed: String) -> String {
        if typed.count > 1, typed.allSatisfy({ !$0.isLetter || $0.isUppercase }) { return word.uppercased() }
        if typed.first?.isUppercase == true { return word.prefix(1).uppercased() + word.dropFirst() }
        return word
    }
}
