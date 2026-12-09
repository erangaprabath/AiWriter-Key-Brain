//
//  MacRefineEngine.swift
//  KeyBrainMac — Services
//
//  Which AI runs a tool on the Mac: the user's own Gemini or ChatGPT key
//  (the shared OwnKeyRefineService, same prompts as the iPhone keyboard).
//  Debug builds also have a Test mode that only uppercases the text, to try
//  the read/replace path without an AI key.
//

import Foundation

enum MacRefineEngine {

    static let testModeKey = "mac.testMode"

    /// The tools offered in the menu and the tool picker, in order.
    static let tools: [RefineMode] = [.transliterate, .improve, .grammar, .friendly, .formal, .flirty, .simplify]

    static var isTestMode: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: testModeKey)
        #else
        false
        #endif
    }

    /// Ready to run tools: Test mode, or an own key is saved.
    static var isReady: Bool {
        isTestMode || OwnKeySetup().hasKey
    }

    static var service: AIRefineService {
        isTestMode ? UppercaseRefineService() : OwnKeyRefineService()
    }

    /// One line under the tool's name in the picker.
    static func subtitle(for mode: RefineMode) -> String {
        switch mode {
        case .transliterate: return "Your language to natural English"
        case .grammar: return "Spelling, grammar, punctuation"
        case .friendly: return "Warm and easy-going"
        case .formal: return "Polished, for work"
        case .flirty: return "Playful and charming"
        default: return mode.subtitle
        }
    }

    /// "Converted to English", "Improved"… for the done bubble.
    static func doneMessage(for mode: RefineMode) -> String {
        switch mode {
        case .transliterate: return "Converted to English"
        case .improve: return "Improved"
        case .grammar: return "Grammar fixed"
        case .simplify: return "Simplified"
        default: return "Made \(mode.title.lowercased())"
        }
    }

    /// SF Symbol for the menu (menus show template icons best).
    static func symbol(for mode: RefineMode) -> String {
        switch mode {
        case .transliterate: return "character.bubble"
        case .improve: return "wand.and.stars"
        case .grammar: return "checkmark.circle"
        case .friendly: return "face.smiling"
        case .formal: return "briefcase"
        case .flirty: return "heart"
        case .simplify: return "text.badge.minus"
        default: return "sparkles"
        }
    }
}

/// Test mode: no AI, just UPPERCASE after a short pause (so "working…" shows).
struct UppercaseRefineService: AIRefineService {
    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.emptyInput }
        try await Task.sleep(for: .milliseconds(700))
        return trimmed.uppercased()
    }
}
