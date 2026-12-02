//
//  AIConsent.swift
//  AiWriter — Core/Domain/Models
//
//  The user's permission to send their text to the external AI service.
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
        String(localized: "Allow AI processing in the Key Brain app to use this tool.")
    }
}
