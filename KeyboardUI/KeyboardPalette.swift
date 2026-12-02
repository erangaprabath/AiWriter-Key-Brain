//
//  KeyboardPalette.swift
//  KeyboardUI (shared)
//
//  Concrete colors for each KeyboardTheme. KeyboardView resolves the palette
//  (each theme has a light and a dark version) and passes
//  it down the environment, so every
//  key, chip and panel card reads `@Environment(\.keyboardPalette)`.
//  All text pairs meet WCAG AA (4.5:1).
//

import SwiftUI

struct KeyboardPalette {
    // Tray and keys
    var base: Color
    var keyFace: Color
    var keyPressed: Color
    var keyFunction: Color
    /// A pressed function key. nil uses `keyFace` (fine when the function
    /// text reads on it; not for white text on violet keys).
    var keyFunctionPressed: Color? = nil
    var keyEdge: Color
    var keyText: Color
    var functionText: Color
    var spaceText: Color

    // Accents
    /// Solid fills with `onAccent` text (return key, Replace, selected tab).
    var accent: Color
    var onAccent: Color = .white
    /// Icons and labels on cards and chips.
    var accentIcon: Color
    var sideTabFill: Color
    var sideTabIcon: Color

    // AI panel
    var panelBackground: Color
    var card: Color
    var cardStroke: Color
    var textPrimary: Color
    var textSecondary: Color
    var suggestionLabel: Color
    var success: Color
    var danger: Color
    var isDark: Bool = false

    static func resolve(_ theme: KeyboardTheme, colorScheme: ColorScheme) -> KeyboardPalette {
        let dark = colorScheme == .dark
        switch theme {
        // Auto looks like Apple's own keyboard in light and dark mode.
        case .auto:     return dark ? .systemDark : .systemLight
        case .lavender: return dark ? .lavenderDark : .lavender
        case .violet:   return dark ? .violetDark : .violet
        case .classic:  return dark ? .classicDark : .classic
        }
    }

    // Every theme sits on iOS's own keyboard background and follows light /
    // dark mode: iOS draws the strip under the keys (🌐 and 🎤) and the
    // keyboard's rounded edge in the system color, and a keyboard extension
    // can't change them, so a background of our own showed as bars there.
    // Themes only change the keys and accents.
    //
    // Auto matches Apple's own keyboard (iOS 26), measured from the system
    // keyboard in the simulator: every key (letters, shift, delete, 123,
    // space, return) is the same color, with no shadow line under the keys.

    /// Apple's light keyboard: white keys on #E2E3E8, black letters.
    static let systemLight = KeyboardPalette(
        base: Color(hex: 0xE2E3E8), keyFace: .white, keyPressed: Color(hex: 0xD1D3D9),
        keyFunction: .white, keyEdge: Color(hex: 0xE2E3E8),
        keyText: .black, functionText: .black, spaceText: Color(hex: 0x6E6E73),
        accent: Theme.accent, accentIcon: Theme.accent,
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: Color(hex: 0xE2E3E8), card: .white, cardStroke: Color(hex: 0xD5D6DB),
        textPrimary: .black, textSecondary: Color(hex: 0x4B4F58),
        suggestionLabel: Theme.pillText, success: Theme.success, danger: Theme.danger
    )

    /// Apple's dark keyboard: #444444 keys on #202020, white letters. Key
    /// Brain's violet stays only on the AI parts (side tab, accents).
    static let systemDark = KeyboardPalette(
        base: Color(hex: 0x202020), keyFace: Color(hex: 0x444444), keyPressed: Color(hex: 0x5E5E5E),
        keyFunction: Color(hex: 0x444444), keyEdge: Color(hex: 0x202020),
        keyText: .white, functionText: .white, spaceText: Color(hex: 0xAEAEB2),
        accent: Theme.accent, accentIcon: Color(hex: 0xA58BFF),
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: Color(hex: 0x202020), card: Color(hex: 0x333333), cardStroke: Color(hex: 0x444444),
        textPrimary: Color(hex: 0xF2F2F7), textSecondary: Color(hex: 0xAEAEB2),
        suggestionLabel: Color(hex: 0xC4B5FF), success: Color(hex: 0x4ADE80), danger: Color(hex: 0xF87171),
        isDark: true
    )

    /// White keys with soft lavender function keys and a lavender shadow line.
    static let lavender = KeyboardPalette(
        base: systemLight.base, keyFace: Theme.keyFace, keyPressed: Theme.keyPressed,
        keyFunction: Theme.keyFunction, keyEdge: Theme.keyEdge,
        keyText: Theme.ink, functionText: Theme.ink, spaceText: Theme.textSecondary,
        accent: Theme.accent, accentIcon: Theme.accent,
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemLight.base, card: Theme.card, cardStroke: Theme.cardStroke,
        textPrimary: Theme.textPrimary, textSecondary: Theme.textSecondary,
        suggestionLabel: Theme.pillText, success: Theme.success, danger: Theme.danger
    )

    /// Dark ink-violet keys (what the Midnight theme had).
    static let lavenderDark = KeyboardPalette(
        base: systemDark.base, keyFace: Color(hex: 0x3A3454), keyPressed: Color(hex: 0x4D466B),
        keyFunction: Color(hex: 0x2C2742), keyEdge: Color(hex: 0x100D1A),
        keyText: Color(hex: 0xF4F2FA), functionText: Color(hex: 0xF4F2FA), spaceText: Color(hex: 0xB9B3CC),
        accent: Theme.accent, accentIcon: Color(hex: 0xA58BFF),
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemDark.base, card: Color(hex: 0x2B2640), cardStroke: Color(hex: 0x3A3454),
        textPrimary: Color(hex: 0xF4F2FA), textSecondary: Color(hex: 0xB9B3CC),
        suggestionLabel: Color(hex: 0xC4B5FF), success: Color(hex: 0x4ADE80), danger: Color(hex: 0xF87171),
        isDark: true
    )

    /// Apple-style letter keys with brand-violet shift, delete, 123 and return.
    static let violet = KeyboardPalette(
        base: systemLight.base, keyFace: .white, keyPressed: Color(hex: 0xD1D3D9),
        keyFunction: Theme.accent, keyFunctionPressed: Color(hex: 0x8A6DFF), keyEdge: systemLight.base,
        keyText: .black, functionText: .white, spaceText: Color(hex: 0x6E6E73),
        accent: Theme.accent, accentIcon: Theme.accent,
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemLight.base, card: .white, cardStroke: Color(hex: 0xD5D6DB),
        textPrimary: .black, textSecondary: Color(hex: 0x4B4F58),
        suggestionLabel: Theme.pillText, success: Theme.success, danger: Theme.danger
    )

    static let violetDark = KeyboardPalette(
        base: systemDark.base, keyFace: Color(hex: 0x444444), keyPressed: Color(hex: 0x5E5E5E),
        keyFunction: Theme.accent, keyFunctionPressed: Color(hex: 0x8A6DFF), keyEdge: systemDark.base,
        keyText: .white, functionText: .white, spaceText: Color(hex: 0xAEAEB2),
        accent: Theme.accent, accentIcon: Color(hex: 0xA58BFF),
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemDark.base, card: Color(hex: 0x333333), cardStroke: Color(hex: 0x444444),
        textPrimary: Color(hex: 0xF2F2F7), textSecondary: Color(hex: 0xAEAEB2),
        suggestionLabel: Color(hex: 0xC4B5FF), success: Color(hex: 0x4ADE80), danger: Color(hex: 0xF87171),
        isDark: true
    )

    /// The older iOS look: gray function keys and a shadow line under each key.
    static let classic = KeyboardPalette(
        base: systemLight.base, keyFace: .white, keyPressed: Color(hex: 0xE5E7EB),
        keyFunction: Color(hex: 0xABB0BC), keyEdge: Color(hex: 0x898A8D),
        keyText: .black, functionText: .black, spaceText: Color(hex: 0x4B4F58),
        accent: Theme.accent, accentIcon: Theme.accent,
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemLight.base, card: .white, cardStroke: Color(hex: 0xE3E5EA),
        textPrimary: .black, textSecondary: Color(hex: 0x4B4F58),
        suggestionLabel: Theme.pillText, success: Theme.success, danger: Theme.danger
    )

    static let classicDark = KeyboardPalette(
        base: systemDark.base, keyFace: Color(hex: 0x58585C), keyPressed: Color(hex: 0x707075),
        keyFunction: Color(hex: 0x353538), keyEdge: Color(hex: 0x0A0A0B),
        keyText: .white, functionText: .white, spaceText: Color(hex: 0xC7C7CC),
        accent: Theme.accent, accentIcon: Color(hex: 0xA58BFF),
        sideTabFill: Theme.accent, sideTabIcon: .white,
        panelBackground: systemDark.base, card: Color(hex: 0x333333), cardStroke: Color(hex: 0x48484A),
        textPrimary: Color(hex: 0xF2F2F7), textSecondary: Color(hex: 0xAEAEB2),
        suggestionLabel: Color(hex: 0xC4B5FF), success: Color(hex: 0x4ADE80), danger: Color(hex: 0xF87171),
        isDark: true
    )
}

// MARK: - Environment

private struct KeyboardPaletteKey: EnvironmentKey {
    static let defaultValue = KeyboardPalette.systemLight
}

private struct KeyboardAILockedKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var keyboardPalette: KeyboardPalette {
        get { self[KeyboardPaletteKey.self] }
        set { self[KeyboardPaletteKey.self] = newValue }
    }

    /// AI tools are locked (no Full Access or no subscription); show a lock.
    var keyboardAILocked: Bool {
        get { self[KeyboardAILockedKey.self] }
        set { self[KeyboardAILockedKey.self] = newValue }
    }
}
