//
//  DummyReplyService.swift
//  AiWriter — Core/Data/Local
//
//  Canned replies for the in-app keyboard preview, which demos the Reply tab
//  without calling any AI.
//

import Foundation

struct DummyReplyService: ReplySuggesting {
    var isAvailable: Bool { true }

    func suggestReplies(to message: String, draft: String?) async throws -> [String] {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ReplyError.noMessage }
        try? await Task.sleep(for: .milliseconds(700))
        try Task.checkCancellation()
        return [
            "Sorry, I can't make it tomorrow. Could we do it online instead?",
            "I won't be able to come in tomorrow — can we move the meeting online?",
            "Thanks for checking! I can't be there tomorrow, but I'm happy to join online."
        ]
    }
}
