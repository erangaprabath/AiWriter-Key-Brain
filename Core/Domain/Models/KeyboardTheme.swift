//
//  KeyboardTheme.swift
//  Core — Domain/Models
//
//  The keyboard's color theme, chosen in the app (Settings › Keyboard ›
//  Appearance) and shared with the keyboard through the App Group. Colors
//  live in KeyboardUI/KeyboardPalette.swift.
//

import Foundation

enum KeyboardTheme: String, CaseIterable, Identifiable, Sendable {
    /// Looks like Apple's keyboard. Every theme follows light / dark mode.
    /// (Midnight was removed: a saved "midnight" falls back to Auto.)
    case auto
    case lavender
    case violet
    case classic

    var id: String { rawValue }

    var title: String {
        switch self {
        case .auto:     return String(localized: "Auto", comment: "Keyboard color theme name: follows light/dark mode")
        case .lavender: return String(localized: "Lavender", comment: "Keyboard color theme name")
        case .violet:   return String(localized: "Violet", comment: "Keyboard color theme name")
        case .classic:  return String(localized: "Classic", comment: "Keyboard color theme name")
        }
    }

    var subtitle: String {
        switch self {
        case .auto:     return String(localized: "Looks just like Apple's keyboard", comment: "Description of the Auto keyboard theme")
        case .lavender: return String(localized: "Soft lavender keys", comment: "Description of the Lavender keyboard theme")
        case .violet:   return String(localized: "Bold violet function keys", comment: "Description of the Violet keyboard theme (shift, delete, 123 and return are violet)")
        case .classic:  return String(localized: "Familiar iOS gray", comment: "Description of the Classic keyboard theme")
        }
    }
}
