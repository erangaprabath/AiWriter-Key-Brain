//
//  OwnKey.swift
//  AiWriter — Core/Domain/Models
//
//  "Bring your own key": the user connects their own AI account (Google
//  Gemini, ChatGPT or both) and Key Brain's AI tools run on it instead of on
//  Key Brain's AI service.
//

import Foundation

/// An AI provider the user can connect with their own API key.
nonisolated enum AIProvider: String, CaseIterable, Identifiable, Sendable {
    case gemini
    case openAI = "openai"

    var id: String { rawValue }

    /// Full name, e.g. under "Connected".
    var name: String {
        switch self {
        case .gemini: return "Google Gemini"
        case .openAI: return "ChatGPT (OpenAI)"
        }
    }

    /// Short name for tabs and sentences.
    var shortName: String {
        switch self {
        case .gemini: return "Gemini"
        case .openAI: return "ChatGPT"
        }
    }

    /// The company that runs it and bills the user.
    var company: String {
        switch self {
        case .gemini: return "Google"
        case .openAI: return "OpenAI"
        }
    }

    /// What the provider calls the key.
    var keyName: String {
        switch self {
        case .gemini: return String(localized: "Gemini API key", comment: "Name of the key the user gets from Google AI Studio")
        case .openAI: return String(localized: "OpenAI API key", comment: "Name of the key the user gets from the OpenAI Platform")
        }
    }

    /// Where the user creates a key.
    var keyPageName: String {
        switch self {
        case .gemini: return "Google AI Studio"
        case .openAI: return "OpenAI Platform"
        }
    }

    /// Where the whole account's usage (and any limits) shows.
    var usagePageURL: URL {
        switch self {
        case .gemini: return URL(string: "https://aistudio.google.com/apikey")!
        case .openAI: return URL(string: "https://platform.openai.com/usage")!
        }
    }

    /// Whether the text has the shape of this provider's key, so a key pasted
    /// straight from the key page can be checked and saved in one tap.
    /// Gemini keys are "AIza" + 35 letters, digits, - or _, or the newer
    /// "AQ." keys AI Studio gives many accounts now; OpenAI keys start with
    /// "sk-". The provider still checks the key itself.
    func looksLikeKey(_ text: String) -> Bool {
        let key = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.contains(where: \.isWhitespace) else { return false }
        switch self {
        case .gemini:
            // Classic keys: "AIza" + 35 characters. Newer AI Studio keys start
            // with "AQ." and are longer, with dots allowed.
            let allowed: (Character) -> Bool = { $0.isASCII && ($0.isLetter || $0.isNumber || "-_.".contains($0)) }
            if key.hasPrefix("AIza") { return key.count == 39 && key.allSatisfy(allowed) }
            if key.hasPrefix("AQ.") { return key.count >= 30 && key.allSatisfy(allowed) }
            return false
        case .openAI:
            return key.hasPrefix("sk-") && key.count >= 20
        }
    }

    var keyPageURL: URL {
        switch self {
        case .gemini: return URL(string: "https://aistudio.google.com/apikey")!
        case .openAI: return URL(string: "https://platform.openai.com/api-keys")!
        }
    }

    /// The provider's own page on what happens to text sent with the key.
    var dataPolicyTitle: String {
        switch self {
        case .gemini: return String(localized: "Read the Gemini API terms", comment: "Link to Google's Gemini API terms")
        case .openAI: return String(localized: "How OpenAI uses your data", comment: "Link to OpenAI's data usage page")
        }
    }

    var dataPolicyURL: URL {
        switch self {
        case .gemini: return URL(string: "https://ai.google.dev/gemini-api/terms")!
        case .openAI: return URL(string: "https://developers.openai.com/api/docs/guides/your-data")!
        }
    }

    /// Lists the models a key can use. Free and read-only, so it doubles as
    /// the key check.
    var modelsURL: URL {
        switch self {
        case .gemini: return URL(string: "https://generativelanguage.googleapis.com/v1beta/models?pageSize=1000")!
        case .openAI: return URL(string: "https://api.openai.com/v1/models")!
        }
    }

    /// Where text is sent to be rewritten: Gemini's generateContent (a plain
    /// request-and-answer call) and OpenAI's Responses API.
    func generateURL(model: String) -> URL {
        switch self {
        case .gemini:
            let name = model.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? model
            return URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(name):generateContent")!
        case .openAI:
            return URL(string: "https://api.openai.com/v1/responses")!
        }
    }

    /// Adds the key as a header (never in the URL, so it can't end up in logs).
    func authorize(_ request: inout URLRequest, key: String) {
        switch self {
        case .gemini:
            request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        case .openAI:
            request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        }
    }

    /// Models tried first, best choice first, when the remote config doesn't
    /// say otherwise. Fast, low-cost models that write well.
    var defaultModels: [String] {
        switch self {
        case .gemini: return ["gemini-3.5-flash-lite", "gemini-flash-latest", "gemini-4-hydrogen"]
        case .openAI: return ["gpt-6.1-terra", "gpt-6-luna"]
        }
    }

    /// Keeps the text models out of a provider's full list, which also has
    /// image, voice, embedding and other special-purpose models.
    func isTextModel(_ id: String) -> Bool {
        let name = id.lowercased()
        let prefixes: [String]
        switch self {
        case .gemini: prefixes = ["gemini-"]
        case .openAI: prefixes = ["gpt-", "chatgpt-", "o1", "o3", "o4"]
        }
        guard prefixes.contains(where: name.hasPrefix) else { return false }
        let excluded = ["image", "tts", "audio", "live", "realtime", "transcribe", "whisper", "embedding",
                        "moderation", "search", "omni", "robotics", "computer-use", "cyber", "translate",
                        "instruct", "vision", "banana"]
        return !excluded.contains(where: name.contains)
    }
}

/// What AI tools run on: Key Brain's own AI service, or one of the user's keys.
/// Only one at a time; the user switches between them in Settings.
nonisolated enum AIEngine: Equatable, Hashable, Sendable {
    case keyBrain
    case own(AIProvider)

    init(storedValue: String?) {
        if let value = storedValue, let provider = AIProvider(rawValue: value) {
            self = .own(provider)
        } else {
            self = .keyBrain
        }
    }

    var storedValue: String {
        switch self {
        case .keyBrain: return "keybrain"
        case .own(let provider): return provider.rawValue
        }
    }

    var provider: AIProvider? {
        if case .own(let provider) = self { return provider }
        return nil
    }
}

/// A key saved on this device.
nonisolated struct SavedOwnKey: Equatable, Sendable {
    let provider: AIProvider
    let key: String
    let savedAt: Date?

    /// Safe to show on screen: first and last four characters only.
    var masked: String {
        guard key.count >= 12 else { return String(repeating: "•", count: 8) }
        return "\(key.prefix(4))••••••••\(key.suffix(4))"
    }
}

nonisolated enum OwnKeyError: LocalizedError, Equatable, Sendable {
    /// Too short, or has spaces in it.
    case malformed
    /// The provider says the key isn't valid.
    case rejected(AIProvider)
    /// The key is real but isn't allowed to use this API.
    case notAllowed(AIProvider)
    case rateLimited(AIProvider)
    /// The account has no API credit left.
    case noCredit(AIProvider)
    /// The key can't use the chosen model (retired, or not on this account).
    case modelUnavailable(AIProvider, model: String)
    case network(AIProvider)
    /// The provider didn't answer in time.
    case timedOut(AIProvider)
    case unexpected(AIProvider, status: Int)
    /// The provider answered without any text (for example a blocked reply).
    case emptyReply(AIProvider)
    /// "Use my key" is on but the key is no longer saved.
    case missingKey
    /// Own Key plan: Key Brain AI isn't included and no own key is saved.
    case keyBrainAINotIncluded
    /// The Keychain refused to save, read or remove the key.
    case storage(status: Int32)

    var errorDescription: String? {
        switch self {
        case .malformed:
            return String(localized: "That doesn't look like a full API key. Copy the whole key and paste it again.")
        case .rejected(let provider):
            return String(localized: "\(provider.company) didn't accept this key. Check that you copied all of it, then try again.",
                          comment: "%@ is the AI company: Google or OpenAI")
        case .notAllowed(let provider):
            return String(localized: "This key isn't allowed to use the \(provider.shortName) API. Check it in \(provider.keyPageName).",
                          comment: "First %@ is Gemini or ChatGPT; second %@ is Google AI Studio or OpenAI Platform")
        case .rateLimited(let provider):
            return String(localized: "\(provider.company) is limiting your key right now. Wait a minute, then try again.",
                          comment: "%@ is the AI company: Google or OpenAI")
        case .noCredit(let provider):
            return String(localized: "Your \(provider.company) account is out of API credit. Add credit in \(provider.keyPageName).",
                          comment: "First %@ is Google or OpenAI; second %@ is Google AI Studio or OpenAI Platform")
        case .modelUnavailable(let provider, let model):
            return String(localized: "Your \(provider.shortName) key can't use \(model). Pick another model in Key Brain's Settings.",
                          comment: "First %@ is Gemini or ChatGPT; second %@ is an AI model id such as gemini-flash-latest")
        case .network(let provider):
            return String(localized: "Couldn't reach \(provider.company). Check your connection and try again.",
                          comment: "%@ is the AI company: Google or OpenAI")
        case .timedOut(let provider):
            return String(localized: "\(provider.company) took too long to answer. Try again, or pick a faster model in Key Brain's Settings.",
                          comment: "%@ is the AI company: Google or OpenAI")
        case .unexpected(let provider, let status):
            return String(localized: "\(provider.company) gave an unexpected answer (\(status)). Try again in a moment.",
                          comment: "%@ is the AI company: Google or OpenAI; the number is an HTTP status code")
        case .emptyReply(let provider):
            return String(localized: "\(provider.shortName) didn't return any text. Try again, or reword your text.",
                          comment: "%@ is Gemini or ChatGPT")
        case .missingKey:
            return String(localized: "Your own AI key is missing. Add it again in Key Brain's Settings.")
        case .keyBrainAINotIncluded:
            return String(localized: "Your Own Key plan runs on your own Gemini or ChatGPT key. Add one in Key Brain's Settings, or upgrade to Pro to use Key Brain AI.")
        case .storage(let status):
            return String(localized: "The key couldn't be saved on this device (\(Int(status))). Try again.",
                          comment: "The number is a Keychain error code")
        }
    }

    /// One short line for the keyboard, where space is tight. The app shows
    /// the full `errorDescription`.
    var shortMessage: String {
        switch self {
        case .malformed:
            return String(localized: "That isn't a full API key.")
        case .rejected(let provider):
            return String(localized: "\(provider.company) didn't accept your key.",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI")
        case .notAllowed(let provider):
            return String(localized: "Your key can't use the \(provider.shortName) API.",
                          comment: "Keyboard error. %@ is Gemini or ChatGPT")
        case .rateLimited(let provider):
            return String(localized: "\(provider.company) is limiting your key. Try again soon.",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI")
        case .noCredit(let provider):
            return String(localized: "Your \(provider.company) account is out of API credit.",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI")
        case .modelUnavailable(_, let model):
            return String(localized: "Your key can't use \(model).",
                          comment: "Keyboard error. %@ is an AI model id such as gemini-flash-latest")
        case .network(let provider):
            return String(localized: "Couldn't reach \(provider.company).",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI")
        case .timedOut(let provider):
            return String(localized: "\(provider.company) took too long. Try again.",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI")
        case .unexpected(let provider, let status):
            return String(localized: "\(provider.company) error (\(status)). Try again.",
                          comment: "Keyboard error. %@ is the AI company: Google or OpenAI; the number is an HTTP status code")
        case .emptyReply(let provider):
            return String(localized: "\(provider.shortName) returned no text. Try again.",
                          comment: "Keyboard error. %@ is Gemini or ChatGPT")
        case .missingKey:
            return String(localized: "Your own AI key is missing.")
        case .keyBrainAINotIncluded:
            return String(localized: "Add your Gemini or ChatGPT key, or upgrade to Pro.")
        case .storage:
            return String(localized: "Couldn't read your saved key.")
        }
    }
}
