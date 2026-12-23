//
//  ReplySuggesting.swift
//  AiWriter — Core/Domain/Services
//
//  Reply suggestions for messages. A keyboard can't read the conversation, so
//  the user copies the message they're replying to; optionally they type what
//  they want to say (in any language, even in English letters) and the
//  replies follow it.
//

import Foundation

protocol ReplySuggesting: Sendable {
    /// Whether replies can be suggested right now (with KIVO AI the
    /// server must support them; see RemoteConfig.Features).
    var isAvailable: Bool { get }

    /// Up to three short replies to `message`, in English. `draft` is what the
    /// user typed (may be rough, in another language or in English letters);
    /// when given, every reply follows it.
    func suggestReplies(to message: String, draft: String?) async throws -> [String]
}

nonisolated enum ReplyError: LocalizedError, Equatable, Sendable {
    /// Nothing copied, or the copied text is empty.
    case noMessage
    /// KIVO AI is chosen and the server doesn't support replies yet.
    case unavailable
    /// The AI answered without any usable reply.
    case noReplies

    var errorDescription: String? {
        switch self {
        case .noMessage:   return String(localized: "Copy the message you're replying to, then try again.")
        case .unavailable: return String(localized: "Reply suggestions need your own AI key for now. Add a free Gemini key in Settings › AI keys.",
                                          comment: "Error when Suggest replies is used with KIVO AI, which can't do it yet")
        case .noReplies:   return String(localized: "No replies came back. Try again.", comment: "The AI returned no reply suggestions")
        }
    }
}

/// The text sent with a reply request, and how replies are read back. Shared
/// by every engine so they all behave the same.
nonisolated enum ReplyFormat {

    /// The longest message or draft sent, so a huge paste can't run up cost.
    static let maxLength = 4000

    /// "Message I received: …" plus, when given, "What I want to say: …".
    static func input(message: String, draft: String?) -> String {
        let message = String(message.trimmingCharacters(in: .whitespacesAndNewlines).prefix(maxLength))
        var text = "Message I received:\n\(message)"
        if let draft = draft?.trimmingCharacters(in: .whitespacesAndNewlines), !draft.isEmpty {
            text += "\n\nWhat I want to say:\n\(String(draft.prefix(maxLength)))"
        }
        return text
    }

    /// Reads up to three replies from the model's answer: one per line, with
    /// any numbering, bullets or wrapping quotes removed.
    static func parse(_ answer: String) -> [String] {
        var replies: [String] = []
        for line in answer.components(separatedBy: .newlines) {
            var reply = line.trimmingCharacters(in: .whitespaces)
            // "1." "1)" "2 -" "-" "•" "*"
            if let range = reply.range(of: #"^(\d{1,2}\s*[.):-]|[-•*])\s*"#, options: .regularExpression) {
                reply.removeSubrange(range)
            }
            // A label such as "Option 1:" or "Short:".
            if let range = reply.range(of: #"^(option|reply)\s*\d{0,2}\s*:\s*"#, options: [.regularExpression, .caseInsensitive]) {
                reply.removeSubrange(range)
            }
            reply = unquote(reply.trimmingCharacters(in: .whitespaces))
            guard !reply.isEmpty, reply != "```", !replies.contains(reply) else { continue }
            replies.append(reply)
            if replies.count == 3 { break }
        }
        return replies
    }

    private static func unquote(_ text: String) -> String {
        let pairs: [(Character, Character)] = [("\"", "\""), ("\u{201C}", "\u{201D}")]
        for (open, close) in pairs where text.count > 2 && text.first == open && text.last == close {
            let inner = text.dropFirst().dropLast()
            if !inner.contains(open) && !inner.contains(close) { return String(inner) }
        }
        return text
    }
}

/// Picks who writes the replies: the user's own key when one is chosen,
/// KIVO's server when it supports replies, otherwise nobody.
struct RoutingReplyService: ReplySuggesting {

    private let ownKey = OwnKeyRefineService()
    private let remote = RemoteRefineService()

    var isAvailable: Bool {
        OwnKeyRouting.activeProvider() != nil
            || (RemoteConfigStore.shared.current.serverSupportsReplies && OwnKeyRouting.keyBrainAIAllowed())
    }

    func suggestReplies(to message: String, draft: String?) async throws -> [String] {
        var replies: [String]
        // Card and bank details stay on the iPhone (see SensitiveDataMasker).
        var masker = SensitiveDataMasker.Session()
        let maskedMessage = masker.mask(message)
        let maskedDraft = draft.map { masker.mask($0) }
        do {
            replies = try await routedReplies(to: maskedMessage, draft: maskedDraft)
            replies = replies.map(masker.restorer.restore)
            WritingStatsStore.recordSuccess()   // for the profile in Settings
        } catch {
            LastErrorLog.record(error, tool: "replies")  // for Contact support
            throw error
        }
        // The user's English spelling, and every reply starts its sentences
        // with a capital, like typed text.
        let spelling = AppSettingsStore.shared.englishSpelling
        return replies.map { SentenceCase.capitalizingSentences(SpellingConverter.convert($0, to: spelling)) }
    }

    private func routedReplies(to message: String, draft: String?) async throws -> [String] {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ReplyError.noMessage }
        guard AppSettingsStore.shared.aiConsent == .granted else { throw AIConsentError.required }
        if OwnKeyRouting.activeProvider() != nil {
            do {
                return try await ownKey.suggestReplies(to: message, draft: draft)
            } catch let error as OwnKeyError where OwnKeyRouting.mayFallBackToKeyBrainAI(after: error)
                                                   && AppAPI.isConfigured
                                                   && RemoteConfigStore.shared.current.serverSupportsReplies {
                // Their providers are down or busy: KIVO AI instead.
                guard let replies = try? await remote.suggestReplies(to: message, draft: draft) else { throw error }
                return replies
            }
        }
        guard OwnKeyRouting.keyBrainAIAllowed() else { throw OwnKeyError.keyBrainAINotIncluded }
        guard RemoteConfigStore.shared.current.serverSupportsReplies else { throw ReplyError.unavailable }
        return try await remote.suggestReplies(to: message, draft: draft)
    }
}
