//
//  Theme.swift
//  AiWriter — App
//
//  "Ink & Violet" — taken straight from the Key Brain logo: ink-black keycaps
//  with one violet AI key. Ink carries text and structure, violet marks the
//  single most important action or the AI moment on each screen.
//
//  Contrast (WCAG): textPrimary on canvas 17.9:1, textSecondary on canvas 6.3:1,
//  white on accent 5.2:1, pillText on pillBackground 5.9:1. textTertiary is
//  3.5:1 — large or decorative text only.
//

import SwiftUI

// `Color(hex:)` is defined once in the shared KeyboardUI module (BrandColors).

enum Theme {

    // MARK: - Brand

    /// The logo's AI-key violet. Primary actions, selection, focus.
    static let accent = Color(hex: 0x6D4AFF)
    /// Lighter violet for gradients and glows (decorative only, not text).
    static let accentBright = Color(hex: 0x8B6BFF)

    /// Logo ink: near-black with a hint of violet. Headlines, ink keycaps.
    static let ink = Color(hex: 0x0E0B1A)
    /// Raised ink surface (keycap face on dark backgrounds).
    static let inkRaised = Color(hex: 0x1D1930)

    /// Keycap lips — the light edge under each key in the logo.
    static let keyLipInk = Color(hex: 0x4A4150)
    static let keyLipViolet = Color(hex: 0x9C88FF)

    /// Kept for existing callers — same as `ink`.
    static let deepPurple = ink
    static let midPurple = Color(hex: 0x1B1433)
    static let indigoGlow = Color(hex: 0x2E2266)

    /// Soft lavender pill (label chips) + its text.
    static let pillBackground = Color(hex: 0xEFEBFF)
    static let pillText = Color(hex: 0x5536E6)

    /// Ink button used on light surfaces.
    static let darkButton = ink

    static let onDarkPrimary = Color.white
    static let onDarkSecondary = Color(hex: 0xC4BEDB)

    // MARK: - Light content surfaces

    /// App canvas behind cards — cool off-white so white cards lift off it.
    static let canvas = Color(hex: 0xF6F5FA)
    static let card = Color.white
    static let cardStroke = Color(hex: 0xE8E5F0)
    static let textPrimary = ink
    static let textSecondary = Color(hex: 0x5C586E)
    static let textTertiary = Color(hex: 0x6E6A82)   // 4.8:1 on canvas, 5.2:1 on white (WCAG AA)
    static let softViolet = Color(hex: 0xF1EEFF)

    // MARK: - Keyboard (extension)

    /// The tray behind the keys.
    static let keyboardBase = Color(hex: 0xE9E6F1)
    /// Letter keys.
    static let keyFace = Color.white
    /// Shift, delete, 123, return…
    static let keyFunction = Color(hex: 0xD3CEE2)
    /// Thin edge under every key (the keycap lip from the logo).
    static let keyEdge = Color(hex: 0xB9B0DA)
    static let keyPressed = Color(hex: 0xE4E0EE)

    // MARK: - Semantic

    static let success = Color(hex: 0x15803D)
    static let successSoft = Color(hex: 0xDCFCE7)
    static let danger = Color(hex: 0xDC2626)

    // MARK: - Elevation (one scale for the whole app)

    static let shadowSoft = Color(hex: 0x1A1033, alpha: 0.06)
    static let shadowLifted = Color(hex: 0x1A1033, alpha: 0.12)

    // MARK: - Gradients

    /// Full-bleed dark hero: ink fading into deep violet.
    static let heroGradient = LinearGradient(
        colors: [Color(hex: 0x0B0914), Color(hex: 0x17122B), Color(hex: 0x2A1D5C)],
        startPoint: .top,
        endPoint: .bottom
    )

    /// Radial glow layered over the hero for the arc-of-light effect.
    static let heroGlow = RadialGradient(
        colors: [Color(hex: 0x6D4AFF, alpha: 0.55), .clear],
        center: .top,
        startRadius: 10,
        endRadius: 420
    )

    /// Pro / premium accent (paywall badge, Pro card). Every stop is ≥4.8:1 with white.
    static let proGradient = LinearGradient(
        colors: [Color(hex: 0x6D4AFF), Color(hex: 0x8E46F5), Color(hex: 0xB8418F)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    /// Soft violet wash behind light-screen heroes (onboarding, paywall).
    static let canvasGlow = RadialGradient(
        colors: [Color(hex: 0x6D4AFF, alpha: 0.16), Color(hex: 0x6D4AFF, alpha: 0)],
        center: .top,
        startRadius: 0,
        endRadius: 460
    )

    /// Subtle tint behind light feature cards.
    static let lightCardTint = LinearGradient(
        colors: [Color(hex: 0xF4F0FF), Color(hex: 0xFBFAFF)],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}
