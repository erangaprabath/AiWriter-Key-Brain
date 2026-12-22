//
//  BrandLogo.swift
//  KeyboardUI (shared)
//
//  The Key Brain mark: a small keyboard — two rows of keys over a spacebar —
//  where one key is the violet AI key with a sparkle. Drawn in vector SwiftUI
//  so the app icon, in-app logo, splash and keyboard all come from one source.
//  (The app icon PNGs are rendered from `AppIconArtwork` below.)
//

import SwiftUI

// MARK: - Sparkle

/// Four-point AI sparkle with concave sides.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2, ry = rect.height / 2
        let pinch: CGFloat = 0.18
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - ry))
        p.addQuadCurve(to: CGPoint(x: c.x + rx, y: c.y), control: CGPoint(x: c.x + rx * pinch, y: c.y - ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + ry), control: CGPoint(x: c.x + rx * pinch, y: c.y + ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x - rx, y: c.y), control: CGPoint(x: c.x - rx * pinch, y: c.y + ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - ry), control: CGPoint(x: c.x - rx * pinch, y: c.y - ry * pinch))
        p.closeSubpath()
        return p
    }
}

// MARK: - Keyboard glyph

struct KeyboardGlyphPalette {
    var key: Color
    var keyLip: Color
    var aiKey: Color
    var aiKeyLip: Color
    var sparkle: Color
    var glow: Color

    /// White keys + violet AI key, for dark backgrounds (icon, splash tile).
    static let onDark = KeyboardGlyphPalette(
        key: .white, keyLip: Color(hex: 0xB9B0DA),
        aiKey: Theme.accent, aiKeyLip: Theme.keyLipViolet,
        sparkle: .white, glow: Theme.accent
    )
    /// Grayscale for the iOS tinted icon (the system applies the tint).
    static let tinted = KeyboardGlyphPalette(
        key: Color(white: 0.55), keyLip: Color(white: 0.32),
        aiKey: .white, aiKeyLip: Color(white: 0.7),
        sparkle: .black, glow: .clear
    )
}

/// The keyboard: [k][k][AI] / [k][k][k] / [ spacebar ].
struct KeyboardGlyph: View {
    /// Number of keys, in reveal order (5 plain keys, spacebar, AI key last).
    static let keyCount = 7

    var width: CGFloat
    var palette: KeyboardGlyphPalette = .onDark
    var revealed: Int = keyCount
    var aiLit: Bool = true

    // Geometry in "key" units: 3 keys + 2 gaps across.
    private var key: CGFloat { width / 3.44 }
    private var gap: CGFloat { key * 0.22 }
    private var lip: CGFloat { key * 0.09 }
    private var radius: CGFloat { key * 0.22 }

    static func height(forWidth width: CGFloat) -> CGFloat {
        let key = width / 3.44
        return key * (1 + 0.22 + 1 + 0.22 + 0.62 + 0.09)
    }

    var body: some View {
        VStack(spacing: gap) {
            HStack(spacing: gap) {
                plainKey(order: 0)
                plainKey(order: 1)
                aiKey
            }
            HStack(spacing: gap) {
                plainKey(order: 2)
                plainKey(order: 3)
                plainKey(order: 4)
            }
            keycap(width: width, height: key * 0.62, face: palette.key, lipColor: palette.keyLip)
                .modifier(GlyphKeyReveal(isShown: revealed > 5))
        }
        .padding(.bottom, lip)
        // Glow sits behind every key so it never tints the AI key's neighbours.
        .background(alignment: .topTrailing) {
            Circle()
                .fill(palette.glow.opacity(aiLit ? 0.55 : 0))
                .frame(width: key * 2, height: key * 2)
                .blur(radius: key * 0.45)
                .offset(x: key * 0.5, y: -key * 0.5)
        }
        .frame(width: width, height: Self.height(forWidth: width))
    }

    private func plainKey(order: Int) -> some View {
        keycap(width: key, height: key, face: palette.key, lipColor: palette.keyLip)
            .modifier(GlyphKeyReveal(isShown: revealed > order))
    }

    private var aiKey: some View {
        keycap(width: key, height: key, face: palette.aiKey, lipColor: palette.aiKeyLip)
            .overlay {
                ZStack(alignment: .topTrailing) {
                    SparkleShape()
                        .fill(palette.sparkle)
                        .frame(width: key * 0.5, height: key * 0.5)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    SparkleShape()
                        .fill(palette.sparkle.opacity(0.85))
                        .frame(width: key * 0.2, height: key * 0.2)
                        .offset(x: -key * 0.14, y: key * 0.13)
                }
                .scaleEffect(aiLit ? 1 : 0.4)
                .opacity(aiLit ? 1 : 0)
            }
            .modifier(GlyphKeyReveal(isShown: revealed > 6))
    }

    private func keycap(width: CGFloat, height: CGFloat, face: Color, lipColor: Color) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return shape.fill(face)
            .frame(width: width, height: height)
            .background(shape.fill(lipColor).offset(y: lip))
    }
}

/// Keys drop in from slightly above and settle — like being typed.
private struct GlyphKeyReveal: ViewModifier {
    let isShown: Bool

    func body(content: Content) -> some View {
        content
            .opacity(isShown ? 1 : 0)
            .scaleEffect(isShown ? 1 : 0.6)
            .offset(y: isShown ? 0 : -8)
    }
}

// MARK: - App icon artwork

/// The full icon: ink background with a violet glow behind the AI key and the
/// keyboard glyph. `cornerRadius` is nil for the exported icon (iOS applies
/// its own mask) and set for in-app tiles.
struct AppIconArtwork: View {
    enum Style { case standard, dark, tinted }

    var size: CGFloat
    var style: Style = .standard
    var rounded: Bool = true
    var revealed: Int = KeyboardGlyph.keyCount
    var aiLit: Bool = true

    var body: some View {
        ZStack {
            background
            KeyboardGlyph(
                width: size * 0.62,
                palette: style == .tinted ? .tinted : .onDark,
                revealed: revealed,
                aiLit: aiLit
            )
            .offset(y: size * 0.01)
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: rounded ? size * 0.2237 : 0, style: .continuous))
    }

    @ViewBuilder private var background: some View {
        switch style {
        case .standard:
            ZStack {
                LinearGradient(colors: [Color(hex: 0x231A4A), Color(hex: 0x0E0B1A)],
                               startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [Theme.accent.opacity(0.45), .clear],
                               center: UnitPoint(x: 0.72, y: 0.3), startRadius: 0, endRadius: size * 0.55)
            }
        case .dark:
            ZStack {
                Color(hex: 0x07060D)
                RadialGradient(colors: [Theme.accent.opacity(0.3), .clear],
                               center: UnitPoint(x: 0.72, y: 0.3), startRadius: 0, endRadius: size * 0.5)
            }
        case .tinted:
            Color.black
        }
    }
}

// MARK: - In-app marks

/// Small brand mark for top bars and heroes — the app icon as a tile.
struct BrandMark: View {
    var size: CGFloat = 36

    var body: some View {
        AppIconArtwork(size: size)
            .shadow(color: Theme.ink.opacity(0.18), radius: size * 0.12, x: 0, y: size * 0.06)
            .accessibilityHidden(true)
    }
}

/// Mark + "Key Brain" wordmark, for headers.
struct BrandLockup: View {
    var size: CGFloat = 30
    var color: Color = Theme.textPrimary

    var body: some View {
        HStack(spacing: 10) {
            BrandMark(size: size)
            // Brand name: never translated.
            Text(verbatim: "Key Brain")
                .font(BrandFont.wordmark(size: size * 0.66))
                .tracking(BrandFont.tracking(size: size * 0.66))
                .foregroundStyle(color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Key Brain"))
    }
}

/// Splash lockup: the icon tile with keys typing in, then the wordmark.
struct BrandLogo: View {
    var size: CGFloat = 128
    var revealed: Int = KeyboardGlyph.keyCount
    var aiLit: Bool = true

    var body: some View {
        VStack(spacing: size * 0.2) {
            AppIconArtwork(size: size, revealed: revealed, aiLit: aiLit)
                .shadow(color: Theme.accent.opacity(aiLit ? 0.35 : 0.12), radius: size * 0.18, x: 0, y: size * 0.1)
            // Brand name: never translated.
            Text(verbatim: "Key Brain")
                .font(BrandFont.wordmark(size: size * 0.3))
                .tracking(BrandFont.tracking(size: size * 0.3))
                .foregroundStyle(Theme.textPrimary)
                .opacity(revealed >= KeyboardGlyph.keyCount ? 1 : 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Key Brain"))
    }
}

// MARK: - Logo keycap (lettered key, used in the Singlish → English illustration)

struct LogoKeycap: View {
    enum Tone { case ink, violet }

    let label: String
    var tone: Tone = .ink
    var width: CGFloat
    var height: CGFloat
    var fontSize: CGFloat

    var body: some View {
        let radius = height * 0.11
        let lip = max(2, height * 0.05)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        Text(label)
            .font(.system(size: fontSize, weight: .heavy))
            .fontWidth(.expanded)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, height * 0.08)
            .frame(width: width, height: height)
            .background(shape.fill(tone == .violet ? Theme.accent : Theme.ink))
            .background(shape.fill(tone == .violet ? Theme.keyLipViolet : Theme.keyLipInk).offset(y: lip))
            .shadow(color: (tone == .violet ? Theme.accent : Theme.ink).opacity(0.22),
                    radius: height * 0.08, x: 0, y: height * 0.06)
    }
}

#Preview {
    VStack(spacing: 32) {
        AppIconArtwork(size: 180)
        BrandLogo()
        BrandLockup()
    }
    .padding()
}
