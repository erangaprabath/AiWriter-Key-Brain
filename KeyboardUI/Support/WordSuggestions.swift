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
    /// The dictionary for the user's English spelling (Settings › English
    /// spelling), so "colour" isn't flagged or "fixed" for a UK user.
    private let language: String = {
        let available = UITextChecker.availableLanguages
        let chosen = AppSettingsStore.shared.englishSpelling.checkerLanguage
        if available.contains(chosen) { return chosen }
        // Canada and Australia without their own dictionary: British is closer.
        if chosen != "en_US", available.contains("en_GB") { return "en_GB" }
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
        let misspelled = spellingFixes && isMisspelled(word)
        return Self.pick(for: word, guesses: misspelled ? guesses(for: word) : [], completions: completions(for: word))
    }

    /// The same suggestions, worked out while typing. The spell checker only
    /// runs on the main thread (where keys are handled too), and its calls can
    /// take a while on a phone, so they're made one at a time: between them,
    /// a key that's waiting is typed first, and a newer word cancels the rest.
    func suggestionsWhileTyping(for word: String, spellingFixes: Bool = true) async throws -> [String] {
        guard !word.isEmpty, word.count <= 32 else { return [] }
        let misspelled = spellingFixes && isMisspelled(word)
        try await Self.letWaitingKeysThrough()
        let completions = completions(for: word)
        var guesses: [String] = []
        if misspelled {
            try await Self.letWaitingKeysThrough()
            guesses = self.guesses(for: word)   // the slowest call
        }
        return Self.pick(for: word, guesses: guesses, completions: completions)
    }

    /// `misspellings(in:isKnown:)` one word at a time, letting keys through
    /// in between (it runs after a sentence, often while the next one starts).
    func misspellingsWhileTyping(in sentence: String, isKnown: (String) -> Bool) async throws -> (count: Int, words: Int) {
        let words = sentence.split { !$0.isLetter && $0 != "'" }.map(String.init)
        var count = 0
        for word in words where word.count > 1 && !isKnown(word) && !Self.isChatShortForm(word) {
            try await Self.letWaitingKeysThrough()
            if isMisspelled(word) { count += 1 }
        }
        return (count, words.count)
    }

    #if DEBUG
    /// How long each step of `suggestionsWhileTyping` takes, in ms (for the benchmark).
    func stepTimes(for word: String, spellingFixes: Bool = true) -> [Double] {
        func time(_ work: () -> Void) -> Double {
            let start = CFAbsoluteTimeGetCurrent(); work(); return (CFAbsoluteTimeGetCurrent() - start) * 1000
        }
        var misspelled = false
        var steps = [time { misspelled = spellingFixes && isMisspelled(word) }, time { _ = completions(for: word) }]
        if misspelled { steps.append(time { _ = guesses(for: word) }) }
        return steps
    }
    #endif

    /// Gives the run loop a turn, so touches already waiting are handled
    /// before the next spell-checker call. Throws if the task was cancelled.
    static func letWaitingKeysThrough() async throws {
        try await Task.sleep(for: .milliseconds(1))
    }

    /// Not in iOS's spelling dictionary (for the user's English spelling).
    func isMisspelled(_ word: String) -> Bool {
        let range = NSRange(location: 0, length: (word as NSString).length)
        return checker.rangeOfMisspelledWord(in: word, range: range, startingAt: 0, wrap: false,
                                             language: language).location != NSNotFound
    }

    /// iOS's spelling fixes for a misspelled word, likeliest first.
    func spellingGuesses(for word: String) -> [String] { guesses(for: word) }

    private func guesses(for word: String) -> [String] {
        let range = NSRange(location: 0, length: (word as NSString).length)
        return checker.guesses(forWordRange: range, in: word, language: language) ?? []
    }

    private func completions(for word: String) -> [String] {
        let range = NSRange(location: 0, length: (word as NSString).length)
        return checker.completions(forPartialWordRange: range, in: word, language: language) ?? []
    }

    /// Two at most, a spelling fix and a completion side by side, shaped
    /// like the word typed (capitalised or not), never the word itself.
    private static func pick(for word: String, guesses: [String], completions: [String]) -> [String] {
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
