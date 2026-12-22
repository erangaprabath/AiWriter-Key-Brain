//
//  CopiedLink.swift
//  AiWriter — Core/Domain/Services
//
//  A copied link isn't a message: Reply, Simplify and Translate have nothing
//  to work on. The keyboard doesn't offer them for a link, and if one is
//  tapped anyway it says so instead of sending the link to the AI.
//

import Foundation

nonisolated enum CopiedLink {

    /// True when the text is a single web link and nothing else, e.g.
    /// "https://example.com/a?b=c" or "www.example.com". A message that only
    /// contains a link ("Look at this https://…") is still a message.
    static func isOnlyLink(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains(where: \.isWhitespace) else { return false }
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return false
        }
        let whole = NSRange(trimmed.startIndex..., in: trimmed)
        guard let match = detector.firstMatch(in: trimmed, options: [], range: whole),
              match.range == whole, let url = match.url else { return false }
        // Web links only: an email address or phone number is matched as a
        // link too, but isn't what this is for.
        return ["http", "https"].contains(url.scheme?.lowercased() ?? "")
    }
}

/// Reply, Simplify or Translate was tapped with a link copied.
nonisolated enum CopiedLinkError: LocalizedError, Equatable, Sendable {
    case link

    var errorDescription: String? {
        String(localized: "You copied a link. Copy a message to reply to, simplify or translate it.",
               comment: "Keyboard error: Reply, Simplify or Translate was tapped while the copied text is only a web link")
    }
}
