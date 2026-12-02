//
//  DesignSystem.swift
//  AiWriter — App
//
//  Reusable building blocks so every screen shares one visual language:
//  lavender pills, big headers, dark-violet gradient heroes, soft white cards,
//  and rounded brand buttons.
//

import SwiftUI

// MARK: - Section pill (lavender label chip)

struct SectionPill: View {
    let text: String
    var icon: String? = nil

    var body: some View {
        HStack(spacing: 6) {
            if let icon {
                Image(systemName: icon).font(.caption2.weight(.bold))
            }
            Text(text)
                .font(.footnote.weight(.semibold))
        }
        .foregroundStyle(Theme.pillText)
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
        .background(Theme.pillBackground)
        .clipShape(Capsule())
    }
}

// MARK: - Screen header (pill + big title + subtitle) for light screens

struct ScreenHeader: View {
    let pill: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionPill(text: pill)
            Text(title)
                .font(.system(size: 32, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if let subtitle {
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Soft white card container

struct BrandCard<Content: View>: View {
    var padding: CGFloat = 18
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.card)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Theme.cardStroke, lineWidth: 1)
            )
            .shadow(color: Theme.shadowSoft, radius: 16, x: 0, y: 8)
    }
}

// MARK: - Keycap button style (the logo's signature)

/// Renders a button as a keycap: a face sitting on a lip. Pressing pushes the
/// face down onto the lip (transform only — no layout shift) with a light tap.
struct KeycapButtonStyle: ButtonStyle {
    var face: Color
    var lip: Color
    var cornerRadius: CGFloat = 16
    var lipHeight: CGFloat = 4

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let pressed = configuration.isPressed
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return configuration.label
            .background(shape.fill(face))
            .offset(y: pressed ? lipHeight - 1 : 0)
            .background(shape.fill(lip).offset(y: lipHeight))
            .padding(.bottom, lipHeight)
            .opacity(isEnabled ? 1 : 0.45)
            .animation(reduceMotion ? nil : .spring(response: 0.18, dampingFraction: 0.7), value: pressed)
            .sensoryFeedback(.impact(weight: .light), trigger: pressed) { _, isDown in isDown }
    }
}

/// Subtle press scale for tappable cards.
struct PressScaleStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

// MARK: - Brand button

enum BrandButtonStyleKind {
    case dark      // ink keycap, white text (primary CTA on light)
    case accent    // violet keycap — the "AI key", white text
    case secondary // white keycap, dark text
    case light     // white keycap on dark heroes
}

struct BrandButton: View {
    let title: String
    var systemImage: String? = "arrow.up.right"
    var kind: BrandButtonStyleKind = .dark
    var isLoading: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if isLoading {
                    ProgressView().tint(foreground)
                } else {
                    Text(title)
                    if let systemImage {
                        Image(systemName: systemImage)
                            // Arrows point the reading direction (Arabic, Urdu: right to left).
                            .flipsForRightToLeftLayoutDirection(systemImage.hasPrefix("arrow") || systemImage.hasPrefix("chevron"))
                    }
                }
            }
            .font(.headline)
            .foregroundStyle(foreground)
            .frame(maxWidth: .infinity, minHeight: 54)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(kind == .secondary ? Theme.cardStroke : .clear, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(KeycapButtonStyle(face: face, lip: lip))
        .disabled(isLoading)
        .accessibilityLabel(title)
    }

    private var foreground: Color {
        switch kind {
        case .dark, .accent: return .white
        case .secondary:     return Theme.textPrimary
        case .light:         return Theme.ink
        }
    }

    private var face: Color {
        switch kind {
        case .dark:      return Theme.ink
        case .accent:    return Theme.accent
        case .secondary: return Theme.card
        case .light:     return .white
        }
    }

    /// Lip colors follow the logo's light edge under each key.
    private var lip: Color {
        switch kind {
        case .dark:      return Theme.keyLipInk
        case .accent:    return Theme.keyLipViolet
        case .secondary: return Color(hex: 0xD9D4E6)
        case .light:     return Color(hex: 0xC9C2E3)
        }
    }
}

// MARK: - Reusable dark-violet gradient hero surface

struct HeroSurface<Content: View>: View {
    var cornerRadius: CGFloat = 28
    @ViewBuilder var content: Content

    var body: some View {
        content
            .background(
                ZStack {
                    Theme.heroGradient
                    Theme.heroGlow.blendMode(.screen).opacity(0.7)
                }
            )
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
}
