//
//  KeyboardStyle.swift
//  AiWriter — Core/Domain/Models
//
//  How the Key Brain keyboard looks. Chosen in the app's Settings and read by
//  the keyboard extension through the shared App Group.
//

import Foundation

enum KeyboardStyle: String, CaseIterable, Identifiable, Sendable {
    /// Full typing keyboard; the AI panel slides in from the side.
    case typingAndAI
    /// AI panel only — for people who type with another keyboard.
    case aiOnly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .typingAndAI: return String(localized: "Typing + AI", comment: "Keyboard style name")
        case .aiOnly:      return String(localized: "AI only", comment: "Keyboard style name")
        }
    }

    var subtitle: String {
        switch self {
        case .typingAndAI: return String(localized: "A full keyboard with AI one tap away")
        case .aiOnly:      return String(localized: "Just the AI tools, no letter keys")
        }
    }
}
