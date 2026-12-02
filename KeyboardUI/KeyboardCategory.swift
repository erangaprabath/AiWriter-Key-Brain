//
//  KeyboardCategory.swift
//  KeyboardUI (shared)
//
//  Groups the keyboard's AI features into a few switchable categories.
//

import Foundation

enum KeyboardCategory: String, CaseIterable, Identifiable {
    case rewrite
    case tone
    /// Write a whole message for a situation from a short idea.
    case write
    /// A copied message: reply suggestions and Simplify (plain words). Called
    /// "Simplify" when reply suggestions aren't available.
    case reply

    var id: String { rawValue }

    /// Display only (localized): compare categories by case, never by title.
    var title: String {
        switch self {
        case .rewrite: return String(localized: "Rewrite", comment: "Keyboard AI panel tab with the rewrite tools (Improve, Fix Grammar…)")
        case .tone:    return String(localized: "Tone", comment: "Keyboard AI panel tab with the tone-of-voice tools (Formal, Casual…)")
        case .write:   return RefineMode.compose.title
        case .reply:   return String(localized: "Reply", comment: "Keyboard AI panel tab that suggests replies to a copied message")
        }
    }

    var icon: String {
        switch self {
        case .rewrite: return "wand.and.stars"
        case .tone:    return "face.smiling"
        case .write:   return "square.and.pencil"
        case .reply:   return "arrowshape.turn.up.left"
        }
    }

    /// Tools in order, tailored by onboarding: people who type in English get
    /// "To English" last, and everyone's favourite tone comes first.
    var modes: [RefineMode] {
        let profile = KeyboardPersonalization.profile
        switch self {
        case .rewrite:
            let tools: [RefineMode] = [.improve, .grammar, .rephrase, .summarize, .makeLonger, .humanize]
            return profile.typesInEnglish ? tools + [.transliterate] : [.transliterate] + tools
        case .tone:
            let tones: [RefineMode] = [.formal, .casual, .positive, .friendly, .relaxed, .confident, .direct, .worried,
                                       .flirty, .romantic, .pickupLine]
            return [profile.tone] + tones.filter { $0 != profile.tone }
        case .write, .reply:
            return []
        }
    }

    /// The categories to show: the copied-message tab (Reply / Simplify) only
    /// when the keyboard can read what was copied (Full Access).
    static func available(replies: Bool) -> [KeyboardCategory] {
        replies ? allCases : [.rewrite, .tone, .write]
    }
}

/// The onboarding answers the keyboard uses (typing style, favourite tone).
/// Read once each time the keyboard appears: decoding them from the App Group
/// on every redraw slowed typing down.
enum KeyboardPersonalization {
    private(set) static var profile = AppSettingsStore.shared.userProfile

    static func reload() {
        profile = AppSettingsStore.shared.userProfile
    }
}
