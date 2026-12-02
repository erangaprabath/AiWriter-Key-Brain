//
//  BrandColors.swift
//  KeyboardUI (shared)
//
//  Brand colors defined in the *shared* module so the keyboard renders the
//  same violet whether it's shown in the app preview or in the real system
//  extension (which doesn't ship the app's AccentColor asset catalog).
//
//  This is the single definition of `Color(hex:)` in the project — the app's
//  Theme reuses it.
//

import SwiftUI

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }

    /// Primary brand violet (mirrors the app's AccentColor).
    static let brandAccent = Color(hex: 0x6D4AFF)
    static let brandAccentBright = Color(hex: 0x8B6BFF)
}
