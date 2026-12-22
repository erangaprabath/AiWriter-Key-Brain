//
//  FirstWinGate.swift
//  AiWriter — Services
//
//  New users get three free rewrites in the app before the paywall, so they see
//  Key Brain work before paying (complaints.md #1: "I never even used it").
//  Only a run that succeeds and actually changes the text uses a free
//  rewrite; a failed or unchanged one doesn't. From then on, people without a
//  plan see the paywall instead.
//
//  The count lives in the Keychain, which iOS keeps when the app is deleted,
//  so reinstalling doesn't give more free rewrites.
//

import Foundation
import Combine
import Security

/// Where the free-rewrite count is kept (swappable for tests).
protocol FreeRunCounting {
    func load() -> Int
    func save(_ count: Int)
}

@MainActor
final class FirstWinGate: ObservableObject {

    static let shared = FirstWinGate()

    /// Free rewrites before the paywall.
    static let freeRuns = 3

    /// Set when a run was stopped for the paywall; MainTabView shows it.
    @Published var isPresentingPaywall = false

    private let counter: FreeRunCounting
    /// Published so the "free rewrites left" note updates after each rewrite.
    @Published private(set) var usedFreeRuns: Int

    init(counter: FreeRunCounting = KeychainFreeRunCounter()) {
        self.counter = counter
        self.usedFreeRuns = counter.load()
    }

    var hasFreeRunLeft: Bool { usedFreeRuns < Self.freeRuns }

    /// Free rewrites still to use (0 when they're all used).
    var freeRunsLeft: Int { max(0, Self.freeRuns - usedFreeRuns) }

    /// Opens the paywall without a blocked run (the note's "See plans").
    func showPlans() { isPresentingPaywall = true }

    /// Call before starting an AI request. Returns false (and asks for the
    /// paywall) when the user has no plan and no free rewrite left.
    func mayRun() -> Bool {
        if SubscriptionManager.shared.hasAccess || hasFreeRunLeft { return true }
        isPresentingPaywall = true
        return false
    }

    /// Call after a rewrite succeeded. A result that's the same as the input
    /// (ignoring spacing and case) doesn't use a free rewrite.
    func recordSuccess(input: String, output: String) {
        guard Self.normalized(input) != Self.normalized(output) else { return }
        recordSuccess()
    }

    /// Call after a request with no before/after text (reply suggestions) succeeded.
    func recordSuccess() {
        guard !SubscriptionManager.shared.hasAccess, hasFreeRunLeft else { return }
        usedFreeRuns += 1
        counter.save(usedFreeRuns)
    }

    private static func normalized(_ text: String) -> String {
        text.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }
}

/// The count as a small Keychain item, readable only on this device.
/// `account` names the count: free rewrites, or onboarding's real tries.
nonisolated struct KeychainFreeRunCounter: FreeRunCounting {

    private static let service = "com.BigDream.keyBrain.free-runs"
    var account = "usedFreeRuns"

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: Self.service,
         kSecAttrAccount as String: account]
    }

    func load() -> Int {
        var query = query
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data, let text = String(data: data, encoding: .utf8),
              let count = Int(text) else { return 0 }
        return count
    }

    func save(_ count: Int) {
        let data = Data(String(count).utf8)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        guard status == errSecItemNotFound else { return }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }
}
