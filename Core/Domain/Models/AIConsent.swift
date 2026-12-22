//
//  AIConsent.swift
//  AiWriter — Core/Domain/Models
//
//  The user's permission to send their text to Google (Gemini) and OpenAI
//  (ChatGPT) for AI processing.
//  Stored in the App Group so the keyboard respects it too. Required by App
//  Review guideline 5.1.2(i) before sharing personal data with third-party AI.
//

import Foundation

enum AIConsent: String, Sendable {
    /// Not asked yet.
    case unknown
    case granted
    case declined
}

enum AIConsentError: LocalizedError {
    case required

    var errorDescription: String? {
        String(localized: "Open Key Brain and allow AI processing (Google Gemini, OpenAI ChatGPT) to use this tool.",
               comment: "Error when an AI tool is used before the user agreed to send text to Google and OpenAI")
    }
}
