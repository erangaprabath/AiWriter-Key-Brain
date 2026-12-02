//
//  OwnKeyUsageStore.swift
//  AiWriter — Core/Data/Settings
//
//  Tokens used with the user's own Gemini / ChatGPT key, counted from each
//  reply's usage numbers, by provider and day. Kept in the App Group so the
//  app and the keyboard add to the same totals. Only Key Brain's own requests
//  on this iPhone: the provider's site has the whole account.
//

import Foundation

/// One day's (or one period's) use of a key.
nonisolated struct OwnKeyUsage: Codable, Equatable, Sendable {
    var requests = 0
    var inputTokens = 0
    var outputTokens = 0

    var totalTokens: Int { inputTokens + outputTokens }

    static let zero = OwnKeyUsage()

    static func + (lhs: OwnKeyUsage, rhs: OwnKeyUsage) -> OwnKeyUsage {
        OwnKeyUsage(requests: lhs.requests + rhs.requests,
                    inputTokens: lhs.inputTokens + rhs.inputTokens,
                    outputTokens: lhs.outputTokens + rhs.outputTokens)
    }
}

nonisolated enum OwnKeyUsageStore {
    private static let key = "ownKey.usage"
    /// Days kept (a little over two months, so "this month" is always whole).
    private static let keepDays = 62
    private static let lock = NSLock()

    /// Adds one request's tokens to today's total for `provider`.
    static func record(_ provider: AIProvider, input: Int, output: Int,
                       on date: Date = Date(), defaults: UserDefaults = AppGroup.defaults) {
        lock.lock(); defer { lock.unlock() }
        var all = load(defaults)
        let id = dayKey(provider, date)
        var day = all[id] ?? .zero
        day.requests += 1
        day.inputTokens += max(0, input)
        day.outputTokens += max(0, output)
        all[id] = day
        prune(&all, today: date)
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: key) }
    }

    /// Today's and this month's use of `provider`.
    static func summary(for provider: AIProvider, now: Date = Date(),
                        defaults: UserDefaults = AppGroup.defaults) -> (today: OwnKeyUsage, month: OwnKeyUsage) {
        let all = load(defaults)
        let today = all[dayKey(provider, now)] ?? .zero
        let monthPrefix = "\(provider.rawValue)|\(String(dayString(now).prefix(7)))"
        let month = all.filter { $0.key.hasPrefix(monthPrefix) }.values.reduce(.zero, +)
        return (today, month)
    }

    /// The last `days` days, oldest first (days without use are zero).
    static func daily(for provider: AIProvider, days: Int = 7, now: Date = Date(),
                      defaults: UserDefaults = AppGroup.defaults) -> [(date: Date, usage: OwnKeyUsage)] {
        let all = load(defaults)
        let calendar = Calendar(identifier: .gregorian)
        return (0..<days).reversed().compactMap { back in
            guard let date = calendar.date(byAdding: .day, value: -back, to: now) else { return nil }
            return (calendar.startOfDay(for: date), all[dayKey(provider, date)] ?? .zero)
        }
    }

    // MARK: - Storage

    private static func load(_ defaults: UserDefaults) -> [String: OwnKeyUsage] {
        guard let data = defaults.data(forKey: key),
              let all = try? JSONDecoder().decode([String: OwnKeyUsage].self, from: data) else { return [:] }
        return all
    }

    private static func prune(_ all: inout [String: OwnKeyUsage], today: Date) {
        guard let cutoff = Calendar(identifier: .gregorian).date(byAdding: .day, value: -keepDays, to: today) else { return }
        let oldest = dayString(cutoff)
        all = all.filter { ($0.key.split(separator: "|").last.map(String.init) ?? "") >= oldest }
    }

    private static func dayKey(_ provider: AIProvider, _ date: Date) -> String {
        "\(provider.rawValue)|\(dayString(date))"
    }

    /// "2026-12-02" in the iPhone's own time zone.
    private static func dayString(_ date: Date) -> String {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
