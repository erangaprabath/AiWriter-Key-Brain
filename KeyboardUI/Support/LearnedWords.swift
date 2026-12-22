//
//  LearnedWords.swift
//  KeyboardUI (shared)
//
//  Words the user types, remembered so they can be suggested: their own
//  language in English letters (karanawa, kohomada), names, slang. iOS's
//  spelling dictionary knows none of these. Kept only on this device, in the
//  keyboard's own storage; Settings › Keyboard › Clear learned words erases it.
//

import Foundation

@MainActor
final class LearnedWords {

    static let shared = LearnedWords()

    private struct Entry: Codable {
        /// As last typed (keeps "iPhone", "WhatsApp").
        var form: String
        var count: Int
        var lastUsed: TimeInterval
    }

    /// A word is suggested once it has been typed this many times, so a
    /// one-off typo isn't.
    private static let minimumUses = 2
    private static let limit = 3000
    private static let storageKey = "keyboard.learnedWords"
    private static let resetKey = "keyboard.learnedWords.reset"

    private let defaults: UserDefaults
    private var words: [String: Entry]
    private var saveTask: Task<Void, Never>?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.storageKey),
           let saved = try? JSONDecoder().decode([String: Entry].self, from: data) {
            words = saved
        } else {
            words = [:]
        }
    }

    /// Remembers a finished word (2 to 30 characters, with a letter in it).
    func learn(_ word: String) {
        let trimmed = word.trimmingCharacters(in: CharacterSet(charactersIn: "'"))
        guard (2...30).contains(trimmed.count), trimmed.contains(where: \.isLetter) else { return }
        let key = trimmed.lowercased()
        var entry = words[key] ?? Entry(form: trimmed, count: 0, lastUsed: 0)
        entry.form = trimmed
        entry.count += 1
        entry.lastUsed = Date().timeIntervalSince1970
        words[key] = entry
        if words.count > Self.limit { prune() }
        scheduleSave()
    }

    /// True once the user has typed it enough to trust it (not a typo).
    func knows(_ word: String) -> Bool {
        (words[word.lowercased()]?.count ?? 0) >= Self.minimumUses
    }

    /// How many times the word has been typed (0 if never).
    func uses(of word: String) -> Int { words[word.lowercased()]?.count ?? 0 }

    /// The word as the user last wrote it ("iPhone"), if learned.
    func form(of word: String) -> String? { words[word.lowercased()]?.form }

    /// Learned words that start with what's typed (but are longer), most used
    /// first, shaped like the typing: "Kar" → "Karanawa".
    func completions(for prefix: String, limit: Int = 2) -> [String] {
        let key = prefix.lowercased()
        guard !key.isEmpty else { return [] }
        let matches = words.lazy
            .filter { $0.key.count > key.count && $0.key.hasPrefix(key) && $0.value.count >= Self.minimumUses }
            .sorted { $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.value.lastUsed > $1.value.lastUsed }
            .prefix(limit)
        let capitalised = prefix.first?.isUppercase == true
        return matches.map { match in
            let form = match.value.form
            return capitalised ? form.prefix(1).uppercased() + form.dropFirst() : form
        }
    }

    /// The words typed most, as last written (for swipe typing), up to `limit`.
    func frequentWords(limit: Int = 300) -> [String] {
        words.values
            .filter { $0.count >= Self.minimumUses }
            .sorted { $0.count > $1.count }
            .prefix(limit)
            .map(\.form)
    }

    /// Clears everything when the app asked (Settings), once per request.
    func applyReset(token: String?) {
        guard let token, token != defaults.string(forKey: Self.resetKey) else { return }
        defaults.set(token, forKey: Self.resetKey)
        words = [:]
        saveTask?.cancel()
        defaults.removeObject(forKey: Self.storageKey)
    }

    /// Drops the least useful words: used once, longest ago.
    private func prune() {
        let keep = words.sorted {
            $0.value.count != $1.value.count ? $0.value.count > $1.value.count : $0.value.lastUsed > $1.value.lastUsed
        }.prefix(Self.limit * 9 / 10)
        words = Dictionary(uniqueKeysWithValues: keep.map { ($0.key, $0.value) })
    }

    /// Saves a moment later, not on every word.
    private func scheduleSave() {
        saveTask?.cancel()
        saveTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard let self, !Task.isCancelled else { return }
            if let data = try? JSONEncoder().encode(self.words) {
                self.defaults.set(data, forKey: Self.storageKey)
            }
        }
    }
}
