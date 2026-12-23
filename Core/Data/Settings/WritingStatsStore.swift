//
//  WritingStatsStore.swift
//  AiWriter — Core/Data/Settings
//
//  The numbers on the profile in Settings: AI requests that worked, tokens the
//  server reports, and how many words were already right each time Fix Grammar
//  ran. Kept in the App Group, so the app and the keyboard add to the same
//  totals. Only counts are saved, never any text.
//

import Foundation

/// One Fix Grammar run: words in the text, and how many stayed as typed.
nonisolated struct GrammarCheck: Codable, Equatable, Sendable {
    let words: Int
    let right: Int
}

nonisolated struct WritingStats: Codable, Equatable, Sendable {
    /// When counting started on this iPhone.
    var since: Date? = nil
    var requests = 0
    /// Tokens the server reported, by month ("2026-12").
    var serverTokens: [String: Int] = [:]
    /// The latest runs, oldest first.
    var checks: [GrammarCheck] = []

    /// Runs needed before there's a score: one text says little.
    static let minimumChecks = 3
    /// The score looks at this many of the latest runs.
    static let scoredChecks = 10

    /// 0–100: the share of words that were already right in the latest runs.
    var score: Int? {
        guard checks.count >= Self.minimumChecks else { return nil }
        return Self.percent(checks.suffix(Self.scoredChecks))
    }

    /// Points up or down from the runs before those; nil until there are enough.
    var change: Int? {
        let earlier = checks.dropLast(Self.scoredChecks).suffix(Self.scoredChecks)
        guard let score, earlier.count >= Self.minimumChecks, let before = Self.percent(earlier) else { return nil }
        return score - before
    }

    private static func percent(_ checks: ArraySlice<GrammarCheck>) -> Int? {
        let words = checks.reduce(0) { $0 + $1.words }
        guard words > 0 else { return nil }
        // Rounded down, so 100 means every word was right.
        return checks.reduce(0) { $0 + $1.right } * 100 / words
    }
}

nonisolated enum WritingStatsStore {
    private static let key = "writing.stats"
    /// Two rounds of scored runs, for the change.
    private static let keepChecks = 2 * WritingStats.scoredChecks
    private static let lock = NSLock()
    /// The last checked text and its fix, in memory only: running Fix Grammar
    /// on the same text again shouldn't move the score.
    nonisolated(unsafe) private static var lastPair: (input: String, output: String)?

    static func load(defaults: UserDefaults = AppGroup.defaults) -> WritingStats {
        guard let data = defaults.data(forKey: key),
              let stats = try? JSONDecoder().decode(WritingStats.self, from: data) else { return WritingStats() }
        return stats
    }

    /// An AI request gave a usable answer.
    static func recordSuccess(now: Date = Date(), defaults: UserDefaults = AppGroup.defaults) {
        update(now: now, defaults: defaults) { $0.requests += 1 }
    }

    static func recordServerTokens(_ count: Int, now: Date = Date(), defaults: UserDefaults = AppGroup.defaults) {
        guard count > 0 else { return }
        update(now: now, defaults: defaults) { $0.serverTokens[month(now), default: 0] += count }
    }

    /// Fix Grammar turned `input` into `output`.
    static func recordGrammar(input: String, output: String, now: Date = Date(),
                              defaults: UserDefaults = AppGroup.defaults) {
        lock.lock()
        let isRepeat = lastPair.map { $0.input == input || $0.output == input } ?? false
        lastPair = (input, output)
        lock.unlock()
        guard !isRepeat, let check = check(input: input, output: output) else { return }
        update(now: now, defaults: defaults) {
            $0.checks = Array(($0.checks + [check]).suffix(keepChecks))
        }
    }

    /// Tokens this month: the user's own keys, plus what the server reported.
    static func tokensThisMonth(now: Date = Date(), defaults: UserDefaults = AppGroup.defaults) -> Int {
        AIProvider.allCases.reduce(load(defaults: defaults).serverTokens[month(now)] ?? 0) {
            $0 + OwnKeyUsageStore.summary(for: $1, now: now, defaults: defaults).month.totalTokens
        }
    }

    // MARK: - Comparing

    /// How many words of the text are still there, in order, after the fix.
    /// Capitals and commas don't count; "dont" and "don't" are different words.
    /// nil for a text too short to say anything.
    static func check(input: String, output: String) -> GrammarCheck? {
        // Long texts are judged by their start, to stay quick in the keyboard.
        let before = Array(words(input).prefix(300)), after = Array(words(output).prefix(330))
        guard before.count >= 3, !after.isEmpty else { return nil }
        // Longest common run of words, kept in one row.
        var row = [Int](repeating: 0, count: after.count + 1)
        for word in before {
            var diagonal = 0
            for (i, other) in after.enumerated() {
                let above = row[i + 1]
                row[i + 1] = word == other ? diagonal + 1 : max(above, row[i])
                diagonal = above
            }
        }
        // A missing word is a mistake too, so the longer text counts.
        return GrammarCheck(words: max(before.count, min(after.count, 300)), right: row[after.count])
    }

    private static func words(_ text: String) -> [String] {
        let text = text.replacingOccurrences(of: "\u{2019}", with: "'")
        var words: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: .byWords) { word, _, _, _ in
            if let word { words.append(word.lowercased()) }
        }
        return words
    }

    // MARK: - Storage

    private static func update(now: Date, defaults: UserDefaults, _ change: (inout WritingStats) -> Void) {
        lock.lock(); defer { lock.unlock() }
        var stats = load(defaults: defaults)
        if stats.since == nil { stats.since = now }
        change(&stats)
        if let data = try? JSONEncoder().encode(stats) { defaults.set(data, forKey: key) }
    }

    private static func month(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", c.year ?? 0, c.month ?? 0)
    }
}
