//
//  WordSuggestions.swift
//  KeyboardUI (shared)
//
//  Word suggestions for the typing keyboard. Custom keyboards can't use
//  Apple's predictive text, so this uses UITextChecker (Apple's on-device
//  spelling dictionary) for completions and spelling fixes. Suggestions are
//  only applied when tapped — no autocorrect, because many people type their
//  own language in English letters (Singlish, Hinglish…), which an English
//  autocorrect would mangle.
//

import UIKit

@MainActor
final class WordSuggestions {

    private let checker = UITextChecker()
    private let language: String = {
        let available = UITextChecker.availableLanguages
        if let preferred = Locale.preferredLanguages.lazy
            .map({ $0.replacingOccurrences(of: "-", with: "_") })
            .first(where: { available.contains($0) && $0.hasPrefix("en") }) {
            return preferred
        }
        return available.contains("en_US") ? "en_US" : (available.first ?? "en_US")
    }()

    /// The partial word right before the cursor ("" after a space or punctuation).
    static func currentWord(in context: String) -> String {
        var word = ""
        for character in context.reversed() {
            guard character.isLetter || character == "'" else { break }
            word.insert(character, at: word.startIndex)
        }
        return word
    }

    /// Up to two suggestions for the word being typed, matching its
    /// capitalisation. A misspelled word gets its best spelling fix and its best
    /// completion side by side (e.g. "runni" → running, runny); a correct word
    /// gets completions (e.g. "meet" → meeting, meets). The word as typed isn't
    /// offered — with no autocorrect, a space already keeps it.
    /// The words in `sentence` the spelling dictionary doesn't know, ignoring
    /// any `isKnown` says are fine (words the user taught the keyboard), and
    /// how many words there are in all.
    func misspellings(in sentence: String, isKnown: (String) -> Bool) -> (count: Int, words: Int) {
        let words = sentence.split { !$0.isLetter && $0 != "'" }.map(String.init)
        var count = 0
        for word in words where word.count > 1 && !isKnown(word) && !Self.isChatShortForm(word) {
            let range = NSRange(location: 0, length: (word as NSString).length)
            let miss = checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false, language: language)
            if miss.location != NSNotFound { count += 1 }
        }
        return (count, words.count)
    }

    /// How people text ("btw", "lol", "im"): not spelling mistakes, so the
    /// "Fix" hint doesn't offer to turn a chat into formal English.
    static func isChatShortForm(_ word: String) -> Bool {
        let word = word.lowercased()
        return chatShortForms.contains(word) || word.wholeMatch(of: /(ha){2,}h?|(he){2,}|l+o+l+|lmf?a+o+/) != nil
    }

    private static let chatShortForms: Set<String> = [
        "btw", "lol", "lmao", "rofl", "tbh", "ngl", "idk", "idc", "rn", "omg", "wdym", "wyd", "hbu", "wbu",
        "tmrw", "tmr", "pls", "plz", "thx", "ty", "tysm", "np", "imo", "imho", "fr", "bc", "cuz", "coz",
        "nvm", "jk", "brb", "ttyl", "gtg", "g2g", "lmk", "smh", "irl", "dm", "fyi", "asap", "ikr", "ily",
        "u", "ur", "r", "ya", "yea", "ye", "yh", "nah", "k", "kk", "ok", "okk", "gonna", "wanna", "gotta",
        "im", "ive", "dont", "cant", "didnt", "doesnt", "isnt", "wasnt", "thats", "whats", "youre", "theyre",
        "ill", "id", "hes", "shes", "lets", "sry", "srry", "bday", "gn", "gm", "hru", "wassup", "sup",
    ]

    /// `spellingFixes: false` gives completions only (for romanized typing).
    func suggestions(for word: String, spellingFixes: Bool = true) -> [String] {
        guard !word.isEmpty, word.count <= 32 else { return [] }
        let range = NSRange(location: 0, length: (word as NSString).length)

        let misspelled = spellingFixes && checker.rangeOfMisspelledWord(
            in: word, range: range, startingAt: 0, wrap: false, language: language
        ).location != NSNotFound
        let guesses = misspelled ? (checker.guesses(forWordRange: range, in: word, language: language) ?? []) : []
        let completions = checker.completions(forPartialWordRange: range, in: word, language: language) ?? []

        // Interleave so a spelling fix and a completion can both make the cut.
        var candidates: [String] = []
        for index in 0..<max(guesses.count, completions.count) {
            if index < completions.count { candidates.append(completions[index]) }
            if index < guesses.count { candidates.append(guesses[index]) }
        }

        let capitalised = word.first?.isUppercase == true
        var seen: Set<String> = [word.lowercased()]
        var picks: [String] = []
        for candidate in candidates where !candidate.contains(" ") {
            let shaped = capitalised ? candidate.prefix(1).uppercased() + candidate.dropFirst() : candidate
            if seen.insert(shaped.lowercased()).inserted { picks.append(shaped) }
            if picks.count == 2 { break }
        }
        return picks
    }
}
