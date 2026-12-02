//
//  UserProfile.swift
//  AiWriter — Core/Domain/Models
//
//  What people tell Key Brain about themselves in onboarding. It stays on
//  this iPhone (App Group) so the app and the keyboard can tailor themselves:
//  the name in greetings, the "To English" sample in their own language, and
//  their favourite tone first on the keyboard.
//

import Foundation

struct UserProfile: Codable, Equatable {
    var name: String = ""
    var typing: TypingLanguage? = nil
    var goals: [WritingGoal] = []
    var tone: RefineMode = .friendly
    /// The tools picked for the keyboard's quick strip, in order; nil until
    /// they choose (then `keyboardQuickTools` gives the defaults).
    var quickTools: [QuickTool]? = nil
    /// The language copied messages are translated into (a Language code);
    /// nil until they choose (then `translateLanguage` guesses).
    var translateTo: String? = nil

    /// Their pick, else the language they type in, else the iPhone's own
    /// (first non-English) language, else English. Not the app's display
    /// language: switching that to try it shouldn't change translations.
    var translateLanguage: Language {
        if let chosen = Language.with(code: translateTo) { return chosen }
        if let typing, typing != .english, let language = Language.with(code: typing.languageCode) { return language }
        let device = Locale.preferredLanguages.lazy
            .compactMap { Locale(identifier: $0).language.languageCode?.identifier }
            .first { $0 != "en" && Language.with(code: $0) != nil }
        return Language.with(code: device) ?? .english
    }

    /// The trimmed name, or nil when they skipped it.
    var firstName: String? {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// People who already type in English don't need "To English" first.
    var typesInEnglish: Bool { typing == .english }

    // MARK: Quick tools (the keyboard's one-tap strip)

    static let maxQuickTools = 3

    /// Everything that can go on the strip: the rewrite tools, Reply, then the tones.
    static let quickToolChoices: [QuickTool] =
        [RefineMode.transliterate, .grammar, .improve, .rephrase, .summarize, .makeLonger, .humanize].map(QuickTool.mode)
        + [.reply, .simplifyMessage, .translateMessage]
        + [RefineMode.friendly, .formal, .confident, .casual, .positive, .relaxed, .direct, .worried,
           .flirty, .romantic, .pickupLine].map(QuickTool.mode)

    /// What the strip shows: their pick, or To English, their tone and Grammar
    /// (Improve instead of To English for people who type in English).
    var keyboardQuickTools: [QuickTool] {
        if let quickTools, !quickTools.isEmpty { return Array(quickTools.prefix(Self.maxQuickTools)) }
        return [.mode(typesInEnglish ? .improve : .transliterate), .mode(tone), .mode(.grammar)]
    }

    var hasCustomQuickTools: Bool { quickTools != nil }

    /// Adds or removes a tool. Returns false (and changes nothing) when it
    /// would leave the strip empty or go over the limit.
    @discardableResult
    mutating func toggleQuickTool(_ tool: QuickTool) -> Bool {
        var tools = keyboardQuickTools
        if let index = tools.firstIndex(of: tool) {
            guard tools.count > 1 else { return false }
            tools.remove(at: index)
        } else {
            guard tools.count < Self.maxQuickTools else { return false }
            tools.append(tool)
        }
        quickTools = tools
        return true
    }

    mutating func resetQuickTools() {
        quickTools = nil
    }
}

// MARK: - Quick tools

/// One button on the keyboard's quick strip: an AI tool or tone, Reply
/// (suggested replies to a copied message) or Simplify (a copied message in
/// simple words). Saved as its name ("improve", "reply"), the same way plain
/// tools were saved before Reply existed.
enum QuickTool: Hashable, Codable, Identifiable {
    case mode(RefineMode)
    case reply
    /// Not .mode(.simplify): that would rewrite the user's own text.
    case simplifyMessage
    /// The copied message in their language (not .mode(.translate)).
    case translateMessage

    var id: String { rawValue }

    var rawValue: String {
        switch self {
        case .mode(let mode): return mode.rawValue
        case .reply: return "reply"
        case .simplifyMessage: return "simplifyMessage"
        case .translateMessage: return "translateMessage"
        }
    }

    init?(rawValue: String) {
        if rawValue == "reply" { self = .reply }
        else if rawValue == "simplifyMessage" { self = .simplifyMessage }
        else if rawValue == "translateMessage" { self = .translateMessage }
        else if let mode = RefineMode(rawValue: rawValue) { self = .mode(mode) }
        else { return nil }
    }

    init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        guard let tool = QuickTool(rawValue: raw) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown quick tool \(raw)"))
        }
        self = tool
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    var title: String {
        switch self {
        case .mode(let mode): return mode.title
        case .reply: return String(localized: "Reply", comment: "Keyboard panel tab: reply suggestions")
        case .simplifyMessage: return RefineMode.simplify.title
        case .translateMessage: return RefineMode.translate.title
        }
    }

    var shortTitle: String {
        switch self {
        case .mode(let mode): return mode.shortTitle
        case .reply, .simplifyMessage, .translateMessage: return title
        }
    }

    var isTone: Bool {
        if case .mode(let mode) = self { return mode.kind == .tone }
        return false
    }
}

// MARK: - How they type

/// How people write: their language in English letters (Singlish…), a
/// language in its own letters (Spanish, French), or plain English.
enum TypingLanguage: String, Codable, CaseIterable, Identifiable {
    case sinhala, tamil, hindi, urdu, bengali, malayalam, nepali, arabic, japanese, spanish, french, english

    var id: String { rawValue }

    /// The language's code, for its name in the current interface language.
    var languageCode: String {
        switch self {
        case .sinhala: return "si"
        case .tamil: return "ta"
        case .hindi: return "hi"
        case .urdu: return "ur"
        case .bengali: return "bn"
        case .malayalam: return "ml"
        case .nepali: return "ne"
        case .arabic: return "ar"
        case .japanese: return "ja"
        case .spanish: return "es"
        case .french: return "fr"
        case .english: return "en"
        }
    }

    /// Typed in English letters (Singlish, Arabizi…) rather than its own.
    var isRomanized: Bool { ![.spanish, .french, .english].contains(self) }

    /// Every option, with the one matching the app's language first (so a
    /// Spanish speaker sees Spanish at the top), English last.
    static func ordered(appLanguage: String) -> [TypingLanguage] {
        let all = allCases
        guard let match = all.first(where: { $0 != .english && $0.languageCode == appLanguage }) else { return all }
        return [match] + all.filter { $0 != match }
    }

    /// What people call typing it in English letters. These are names, so
    /// they stay the same in every interface language.
    var mixName: String {
        switch self {
        case .sinhala: return "Singlish"
        case .tamil: return "Tanglish"
        case .hindi: return "Hinglish"
        case .urdu: return "Roman Urdu"
        case .bengali: return "Banglish"
        case .malayalam: return "Manglish"
        case .nepali: return "Roman Nepali"
        case .arabic: return "Arabizi"
        case .japanese: return "Romaji"
        case .spanish, .french: return AppLanguage.nativeName(languageCode)
        case .english: return "English"
        }
    }

    /// The language's name in the interface language, e.g. "Sinhala".
    var languageName: String { AppLanguage.localizedName(languageCode) }

    /// A typical message typed this way, and Key Brain's English for it.
    /// Sample input and output, so neither is translated.
    var sample: (typed: String, english: String) {
        switch self {
        case .sinhala: return ("mata heta office enna bæ, meeting eka online karamu",
                               "I can't come to the office tomorrow, so let's have the meeting online.")
        case .tamil: return ("naan konjam late-aa varuven, wait pannunga",
                             "I'll be a little late, please wait for me.")
        case .hindi: return ("kal milte hain, late mat hona",
                             "See you tomorrow, don't be late.")
        case .urdu: return ("main thori der mein pohanch raha hoon",
                            "I'll be there in a little while.")
        case .bengali: return ("tomar sathe pore kotha bolbo",
                               "I'll talk to you later.")
        case .malayalam: return ("ningal evide aanu? njan office-il ethi",
                                 "Where are you? I've reached the office.")
        case .nepali: return ("khana khanu bhayo? ma ali dhilo aauchu",
                              "Have you eaten? I'll come a little late.")
        case .arabic: return ("shukran kteer 3al mosa3de",
                              "Thank you so much for the help.")
        case .japanese: return ("ashita ikenai, gomen ne",
                                "Sorry, I can't go tomorrow.")
        // Spanish and French as people type them quickly: English letters, no accents.
        case .spanish: return ("manana no puedo ir a la ofi, hacemos la reunion online?",
                               "I can't come to the office tomorrow. Can we have the meeting online?")
        case .french: return ("demain je peux pas venir au bureau, on fait la reunion en ligne?",
                              "I can't come to the office tomorrow. Shall we have the meeting online?")
        case .english: return ("i want go meeting tmrw morning, can u share link pls",
                               "I'd like to join tomorrow morning's meeting. Could you share the link?")
        }
    }
}

// MARK: - What they write

enum WritingGoal: String, Codable, CaseIterable, Identifiable {
    case work, email, friends, social, study, customers, jobs

    var id: String { rawValue }

    var emoji: String {
        switch self {
        case .work: return "💼"
        case .email: return "✉️"
        case .friends: return "💬"
        case .social: return "📱"
        case .study: return "🎓"
        case .customers: return "🛍️"
        case .jobs: return "📄"
        }
    }

    var title: String {
        switch self {
        case .work: return String(localized: "Work messages", comment: "Onboarding: what people write most")
        case .email: return String(localized: "Emails", comment: "Onboarding: what people write most")
        case .friends: return String(localized: "Chats with friends & family", comment: "Onboarding: what people write most")
        case .social: return String(localized: "Social media posts", comment: "Onboarding: what people write most")
        case .study: return String(localized: "Studies & assignments", comment: "Onboarding: what people write most")
        case .customers: return String(localized: "Customer messages", comment: "Onboarding: what people write most (for small businesses)")
        case .jobs: return String(localized: "Job applications", comment: "Onboarding: what people write most")
        }
    }
}
