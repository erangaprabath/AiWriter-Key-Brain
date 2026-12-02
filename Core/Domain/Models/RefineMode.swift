//
//  RefineMode.swift
//  AiWriter — Core/Domain/Models
//
//  Every AI capability the app offers. Grouped into tools, tones, and humanize.
//  Add a case here + a dummy transform in DummyResponder and it appears in the UI.
//

import Foundation

enum ToolKind: Sendable {
    case tool
    case tone
    case humanize
}

enum RefineMode: String, CaseIterable, Codable, Identifiable, Sendable {
    // Tools
    case improve
    case grammar
    case rephrase
    case summarize
    case makeLonger
    case simplify
    case translate
    case explain
    case transliterate
    // Tones
    case formal
    case casual
    case positive
    case worried
    case friendly
    case relaxed
    case direct
    case confident
    case flirty
    case romantic
    /// Turns the message into a playful, sweet pick-up line.
    case pickupLine
    // Special
    case humanize
    /// Writes a whole message for a WritingSituation from a short idea (the
    /// situation travels in `targetLanguage`; see RefinePrompts).
    case compose

    var id: String { rawValue }

    // MARK: - Curated groups

    static let tools: [RefineMode] = [
        .improve, .grammar, .rephrase, .summarize, .makeLonger,
        .simplify, .translate, .explain
    ]
    static let tones: [RefineMode] = [
        .formal, .casual, .positive, .worried, .friendly, .relaxed, .direct, .confident,
        .flirty, .romantic, .pickupLine
    ]
    /// Compact set surfaced on the keyboard rail.
    static let keyboardModes: [RefineMode] = [
        .grammar, .improve, .rephrase, .summarize, .makeLonger, .formal, .casual
    ]

    var kind: ToolKind {
        switch self {
        case .humanize: return .humanize
        case .formal, .casual, .positive, .worried, .friendly, .relaxed, .direct, .confident,
             .flirty, .romantic, .pickupLine:
            return .tone
        default: return .tool
        }
    }

    var endpointPath: String { "/v1/refine/\(rawValue)" }

    /// The exact `type` value the backend expects. Modes without a mapping are
    /// not supported by the remote API and fall back to the offline model.
    var apiType: String? {
        switch self {
        case .transliterate: return "To English"
        case .improve:       return "Improve"
        case .grammar:       return "Fix grammar"
        case .rephrase:      return "Rephrase"
        case .summarize:     return "Summarize"
        case .makeLonger:    return "Make longer"
        case .humanize:      return "Humanize"
        // Sent as "Summarize" until the server has its own (RemoteRefineService).
        case .simplify:      return "Simplify"
        default:             return nil
        }
    }

    /// The server's `tone_type` for a tone (sent with type "Tone"). nil for
    /// tones the server doesn't have yet (they use the offline fallback).
    var serverToneType: String? {
        switch self {
        case .friendly:  return "Friendly"
        case .formal:    return "Formal"
        case .casual:    return "Casual"
        case .positive:  return "Positive"
        case .relaxed:   return "Relaxed"
        case .confident: return "Confident"
        case .direct:    return "Direct"
        case .worried:   return "Worried"
        default:         return nil
        }
    }

    /// Key Brain's server can run this (a tool type or a tone).
    var runsOnServer: Bool { apiType != nil || serverToneType != nil }

    // MARK: - Display

    var title: String {
        switch self {
        case .improve:           return String(localized: "Improve", comment: "AI tool name: improve the user's text")
        case .grammar:           return String(localized: "Fix Grammar", comment: "AI tool name")
        case .rephrase:          return String(localized: "Rephrase", comment: "AI tool name")
        case .summarize:         return String(localized: "Summarize", comment: "AI tool name")
        case .makeLonger:        return String(localized: "Make Longer", comment: "AI tool name: expand the user's text")
        case .simplify:          return String(localized: "Simplify", comment: "AI tool name")
        case .translate:         return String(localized: "Translate", comment: "AI tool name")
        case .explain:           return String(localized: "Explain", comment: "AI tool name: explain what the text means")
        case .transliterate:     return String(localized: "To English", comment: "AI tool name: convert text typed in another language or in English letters into English")
        case .formal:            return String(localized: "Formal", comment: "Tone name for rewriting text")
        case .casual:            return String(localized: "Casual", comment: "Tone name for rewriting text")
        case .positive:          return String(localized: "Positive", comment: "Tone name for rewriting text")
        case .worried:           return String(localized: "Worried", comment: "Tone name for rewriting text")
        case .friendly:          return String(localized: "Friendly", comment: "Tone name for rewriting text")
        case .relaxed:           return String(localized: "Relaxed", comment: "Tone name for rewriting text")
        case .direct:            return String(localized: "Direct", comment: "Tone name for rewriting text: to the point")
        case .confident:         return String(localized: "Confident", comment: "Tone name for rewriting text")
        case .compose:           return String(localized: "Write", comment: "Keyboard tab and action: write a whole message for a situation")
        case .flirty:            return String(localized: "Flirty", comment: "Tone name for rewriting text: playful and flirtatious")
        case .romantic:          return String(localized: "Romantic", comment: "Tone name for rewriting text: loving and affectionate")
        case .pickupLine:        return String(localized: "Pick-up Line", comment: "Tone name: turns the text into a playful, sweet pick-up line")
        case .humanize:          return String(localized: "Humanize", comment: "AI tool name: make text sound written by a person")
        }
    }

    /// Compact label for tight spaces (the keyboard's quick strip).
    var shortTitle: String {
        switch self {
        case .grammar:    return String(localized: "Grammar", comment: "Short AI tool name for Fix Grammar (keyboard quick strip)")
        case .makeLonger: return String(localized: "Longer", comment: "Short AI tool name for Make Longer (keyboard quick strip)")
        default:          return title
        }
    }

    /// Shown while the tool runs, e.g. "Improving".
    var progressTitle: String {
        switch self {
        case .improve:       return String(localized: "Improving", comment: "Shown while the Improve tool runs")
        case .grammar:       return String(localized: "Fixing grammar", comment: "Shown while the Fix Grammar tool runs")
        case .rephrase:      return String(localized: "Rephrasing", comment: "Shown while the Rephrase tool runs")
        case .summarize:     return String(localized: "Summarizing", comment: "Shown while the Summarize tool runs")
        case .makeLonger:    return String(localized: "Expanding", comment: "Shown while the Make Longer tool runs")
        case .simplify:      return String(localized: "Simplifying", comment: "Shown while the Simplify tool runs")
        case .translate:     return String(localized: "Translating", comment: "Shown while the Translate tool runs")
        case .explain:       return String(localized: "Explaining", comment: "Shown while the Explain tool runs")
        case .transliterate: return String(localized: "Converting to English", comment: "Shown while the To English tool runs")
        case .humanize:      return String(localized: "Humanizing", comment: "Shown while the Humanize tool runs")
        case .formal:        return String(localized: "Making it formal", comment: "Shown while the Formal tone runs")
        case .casual:        return String(localized: "Making it casual", comment: "Shown while the Casual tone runs")
        case .positive:      return String(localized: "Making it positive", comment: "Shown while the Positive tone runs")
        case .worried:       return String(localized: "Making it worried", comment: "Shown while the Worried tone runs")
        case .friendly:      return String(localized: "Making it friendly", comment: "Shown while the Friendly tone runs")
        case .relaxed:       return String(localized: "Making it relaxed", comment: "Shown while the Relaxed tone runs")
        case .direct:        return String(localized: "Making it direct", comment: "Shown while the Direct tone runs")
        case .confident:     return String(localized: "Making it confident", comment: "Shown while the Confident tone runs")
        case .compose:       return String(localized: "Writing your message", comment: "Shown while Key Brain writes a message for a situation")
        case .flirty:        return String(localized: "Making it flirty", comment: "Shown while the Flirty tone runs")
        case .romantic:      return String(localized: "Making it romantic", comment: "Shown while the Romantic tone runs")
        case .pickupLine:    return String(localized: "Writing a pick-up line", comment: "Shown while the Pick-up Line tone runs")
        }
    }

    /// SF Symbol for every mode (the keyboard rail still shows `emoji` for tones).
    var symbol: String {
        switch self {
        case .improve:           return "wand.and.stars"
        case .grammar:           return "checkmark.seal"
        case .rephrase:          return "arrow.triangle.2.circlepath"
        case .summarize:         return "text.append"
        case .makeLonger:        return "arrow.up.left.and.arrow.down.right"
        case .simplify:          return "sparkles"
        case .translate:         return "globe"
        case .explain:           return "questionmark.circle"
        case .transliterate:     return "character.book.closed"
        case .humanize:          return "person.wave.2"
        case .formal:            return "briefcase"
        case .casual:            return "cup.and.saucer"
        case .positive:          return "sun.max"
        case .worried:           return "exclamationmark.bubble"
        case .friendly:          return "face.smiling"
        case .relaxed:           return "leaf"
        case .direct:            return "scope"
        case .confident:         return "bolt"
        case .compose:           return "square.and.pencil"
        case .flirty:            return "face.smiling"
        case .romantic:          return "heart"
        case .pickupLine:        return "heart.text.square"
        }
    }

    /// Emoji used for tone pills.
    var emoji: String {
        switch self {
        case .formal:    return "💼"
        case .casual:    return "😎"
        case .positive:  return "😊"
        case .worried:   return "😟"
        case .friendly:  return "🤝"
        case .relaxed:   return "😌"
        case .direct:    return "🎯"
        case .confident: return "💪"
        case .flirty:    return "😉"
        case .romantic:  return "❤️"
        case .pickupLine: return "💘"
        default:         return "✨"
        }
    }

    var subtitle: String {
        switch self {
        case .improve:           return String(localized: "Better clarity & flow", comment: "Description of the Improve tool")
        case .grammar:           return String(localized: "Correct grammar, punctuation, and spelling", comment: "Description of the Fix Grammar tool")
        case .rephrase:          return String(localized: "Say it a different way", comment: "Description of the Rephrase tool")
        case .summarize:         return String(localized: "Get a concise version of the text", comment: "Description of the Summarize tool")
        case .makeLonger:        return String(localized: "Expand with more detail", comment: "Description of the Make Longer tool")
        case .simplify:          return String(localized: "Make complex text simple", comment: "Description of the Simplify tool")
        case .translate:         return String(localized: "Convert text into another language", comment: "Description of the Translate tool")
        case .explain:           return String(localized: "Clarify difficult text", comment: "Description of the Explain tool")
        case .transliterate:     return String(localized: "Your language, even typed in English letters, to English", comment: "Description of the To English tool: e.g. Sinhala typed as 'mama gedara yanawa' becomes English")
        default:                 return ""
        }
    }

    /// Sent to the backend with the text (RefineRequest), so it stays in English.
    var instruction: String {
        switch self {
        case .improve:           return "Improve the writing: clearer, more engaging, well-structured, keeping the meaning."
        case .grammar:           return "Correct spelling, grammar and punctuation while keeping the wording close to the original."
        case .rephrase:          return "Rephrase to improve clarity and flow while preserving meaning."
        case .summarize:         return "Summarize the text concisely, keeping only the key points."
        case .makeLonger:        return "Expand the text with more detail and elaboration, keeping the same intent."
        case .simplify:          return "Simplify the text so it is easy to read and understand."
        case .translate:         return "Translate the text into the requested language, fluent and natural."
        case .explain:           return "Explain what the text means in clear, simple terms."
        case .transliterate:     return "The text may be written in any language, including romanized/Latin-letter forms (Singlish, Hinglish, Tanglish, Arabizi, etc.). Automatically detect the language and translate it into fluent, natural English."
        case .formal:            return "Rewrite in a professional, formal tone."
        case .casual:            return "Rewrite in a relaxed, casual tone."
        case .positive:          return "Rewrite with a positive, upbeat tone."
        case .worried:           return "Rewrite with a concerned, cautious tone."
        case .friendly:          return "Rewrite in a warm, friendly tone."
        case .relaxed:           return "Rewrite in a calm, relaxed tone."
        case .direct:            return "Rewrite to be direct and to the point."
        case .confident:         return "Rewrite in a confident, assertive tone."
        case .compose:           return "Write a complete message for the situation from the idea."
        case .flirty:            return "Rewrite in a playful, flirty tone."
        case .romantic:          return "Rewrite in a warm, romantic tone."
        case .pickupLine:        return "Turn the text into a playful, sweet pick-up line."
        case .humanize:          return "Rewrite so it reads naturally and human-like, removing robotic phrasing."
        }
    }
}
