//
//  DummyResponder.swift
//  AiWriter — Core/Data/Local
//
//  Canned per-feature output used by MockHTTPSession while no real API is set.
//  The real backend address comes from the remote config (RemoteConfig.swift).
//

import Foundation

enum DummyResponder {

    static func transform(_ text: String, mode: RefineMode, language: String?, source: String? = nil) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return "" }

        switch mode {
        case .improve:           return improve(trimmed)
        case .grammar:           return fixGrammar(trimmed)
        case .rephrase:          return "In other words, \(lowerFirst(fixGrammar(trimmed)))"
        case .summarize:         return summarize(trimmed)
        case .makeLonger:        return "\(fixGrammar(trimmed)) To elaborate, this matters because it adds useful context and helps the reader fully grasp the intent behind it."
        case .simplify:          return "Simply put, \(lowerFirst(fixGrammar(trimmed)))"
        case .translate:         return translate(trimmed, language: language)
        case .explain:           return "Here's what this means: \(lowerFirst(fixGrammar(trimmed))) In short, it explains the main idea clearly."
        case .transliterate:     return transliterate(trimmed, source: source)
        case .formal:            return "Dear reader, \(lowerFirst(fixGrammar(trimmed))) Kind regards."
        case .casual:            return "Hey! \(fixGrammar(trimmed)) 😄"
        case .positive:          return "Great news — \(lowerFirst(fixGrammar(trimmed))) 🎉"
        case .worried:           return "I'm a little concerned, but \(lowerFirst(fixGrammar(trimmed)))"
        case .friendly:          return "Hi there! \(fixGrammar(trimmed)) Hope that helps 🙂"
        case .relaxed:           return "No rush — \(lowerFirst(fixGrammar(trimmed)))"
        case .direct:            return summarize(fixGrammar(trimmed))
        case .confident:         return "Absolutely. \(fixGrammar(trimmed))"
        case .compose:           return "Hi, \(lowerFirst(fixGrammar(trimmed))) Thank you."
        case .flirty:            return "\(fixGrammar(trimmed)) 😉"
        case .romantic:          return "\(fixGrammar(trimmed)) Thinking of you ❤️"
        case .pickupLine:        return "Are you a message? Because \(lowerFirst(fixGrammar(trimmed))) 💘"
        case .humanize:          return humanize(trimmed)
        }
    }

    // MARK: - Transforms

    private static func fixGrammar(_ text: String) -> String {
        var padded = " \(text) "
        let fixes: [(String, String)] = [
            (" i ", " I "), (" dont ", " don't "), (" cant ", " can't "), (" wont ", " won't "),
            (" im ", " I'm "), (" ive ", " I've "), (" u ", " you "), (" ur ", " your "),
            (" thats ", " that's "), (" wanna ", " want to "), (" gonna ", " going to "),
            (" teh ", " the "), (" recieve ", " receive "), (" alot ", " a lot "),
            (" definately ", " definitely "), (" sentance ", " sentence "), (" corect ", " correct ")
        ]
        for (wrong, right) in fixes {
            padded = padded.replacingOccurrences(of: wrong, with: right, options: .caseInsensitive)
        }
        var out = capitalize(padded.trimmingCharacters(in: .whitespaces))
        if let last = out.last, !".!?".contains(last) { out += "." }
        return out
    }

    private static func improve(_ text: String) -> String {
        let base = fixGrammar(text)
        return "\(base) Overall, the message now reads more clearly and confidently."
    }

    private static func summarize(_ text: String) -> String {
        let sentences = fixGrammar(text)
            .split(whereSeparator: { ".!?".contains($0) })
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        let first = sentences.first ?? fixGrammar(text)
        return "In summary: \(lowerFirst(first))."
    }

    private static func translate(_ text: String, language: String?) -> String {
        let lang = Language.all.first { $0.code == language } ?? Language.english
        return "〔\(lang.flag) \(lang.name)〕 \(fixGrammar(text))"
    }

    private static func humanize(_ text: String) -> String {
        let base = fixGrammar(text)
        return "\(base) You know, it just flows more naturally when you put it that way."
    }

    /// Romanized language → English. Uses a small Singlish glossary as a demo;
    /// for other sources it cleans the text (the real API does the translation).
    private static func transliterate(_ text: String, source: String?) -> String {
        let glossary: [(String, String)] = [
            (" mata ", " I "), (" oyata ", " you "), (" enna ", " to come "),
            (" yanna ", " to go "), (" puluwan ", " can "), (" bae ", " cannot "),
            (" hondai ", " good "), (" kohomada ", " how are you "), (" karanna ", " to do "),
            (" oni ", " need "), (" thiyenawa ", " have "), (" ganna ", " to get "),
            (" denna ", " to give "), (" kanna ", " to eat "), (" bonna ", " to drink "),
            (" balanna ", " to look "), (" kiyanna ", " to say "),
            // common Hinglish / Roman Urdu
            (" mujhe ", " I "), (" ghar ", " home "), (" jana ", " to go "), (" hai ", " "),
            (" nahi ", " not "), (" kaise ", " how "), (" ho ", " are you ")
        ]
        var padded = " \(text.lowercased()) "
        for (s, e) in glossary { padded = padded.replacingOccurrences(of: s, with: e) }
        var out = capitalize(padded.replacingOccurrences(of: "  ", with: " ").trimmingCharacters(in: .whitespaces))
        if let last = out.last, !".!?".contains(last) { out += "." }
        return out
    }

    // MARK: - Helpers

    private static func capitalize(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).uppercased() + text.dropFirst()
    }

    private static func lowerFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).lowercased() + text.dropFirst()
    }
}
