//
//  Poster.swift
//  Key Brain — App Store screenshot renderer
//
//  The bold style: saturated gradient backgrounds, a big headline with one
//  word on a yellow marker, floating stickers and cards around the phone.
//  Every poster is drawn on the 1320 × 2868 canvas and scaled for other sizes.
//

import SwiftUI
import AppKit

// MARK: - Colours

/// Brand violet and ink, white, and one accent: the yellow marker.
enum Pop {
    static let marker = Color(hex: 0xFFE066)
    static let markerText = Color(hex: 0x1A1033)
}

/// Two brand backgrounds only, alternated down the set.
enum PosterTheme {
    case dark, violet

    var stops: [Color] {
        switch self {
        case .dark:   return [Color(hex: 0x0E0B1A), Color(hex: 0x1A1342), Color(hex: 0x2E1F72)]
        case .violet: return [Color(hex: 0x3A22C9), Color(hex: 0x5B3BF0), Color(hex: 0x7B5CFF)]
        }
    }

    var glowA: Color { self == .dark ? Ink.violet : Color(hex: 0x9B82FF) }
    var glowB: Color { self == .dark ? Color(hex: 0x4B33C9) : Color(hex: 0x2A18A8) }
}

// MARK: - Background

struct PosterBackground: View {
    let theme: PosterTheme

    /// Fixed sparkle positions (x, y, size, opacity).
    private let sparkles: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (120, 230, 54, 0.55), (1210, 170, 40, 0.45), (1180, 560, 70, 0.35),
        (90, 760, 34, 0.35), (1250, 1500, 46, 0.30), (70, 1900, 58, 0.28),
        (1230, 2400, 36, 0.30), (160, 2650, 44, 0.25)
    ]

    var body: some View {
        ZStack {
            LinearGradient(colors: theme.stops, startPoint: .topLeading, endPoint: .bottomTrailing)
            Circle().fill(theme.glowA.opacity(0.55)).frame(width: 1200, height: 1200)
                .blur(radius: 220).offset(x: 420, y: -900)
            Circle().fill(theme.glowB.opacity(0.55)).frame(width: 1100, height: 1100)
                .blur(radius: 240).offset(x: -480, y: 700)
            Circle().fill(Color.white.opacity(0.10)).frame(width: 900, height: 900)
                .blur(radius: 200).offset(x: 300, y: 1300)
            // Big faint rings for depth.
            Circle().stroke(Color.white.opacity(0.07), lineWidth: 3).frame(width: 1500, height: 1500).offset(x: 700, y: -500)
            Circle().stroke(Color.white.opacity(0.06), lineWidth: 3).frame(width: 1100, height: 1100).offset(x: -700, y: 1500)
            ForEach(Array(sparkles.enumerated()), id: \.offset) { _, s in
                SparkleShape().fill(Color.white.opacity(s.3))
                    .frame(width: s.2, height: s.2)
                    .position(x: s.0, y: s.1)
            }
        }
        .frame(width: Shot.width, height: Shot.height)
        .clipped()
    }
}

// MARK: - Headline

/// Brand chip + two-line headline; `highlight` sits on a yellow marker.
struct PosterHeadline: View {
    let line1: String
    var prefix: String = ""
    let highlight: String
    var suffix: String = ""
    let subtitle: String
    var size: CGFloat = 116

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                BrandMark(size: 58)
                Text("Key Brain")
                    .font(.system(size: 38, weight: .heavy))
                    .fontWidth(.expanded)
                    .foregroundStyle(.white)
            }
            .padding(.leading, 10).padding(.trailing, 28).padding(.vertical, 10)
            .background(Color.white.opacity(0.14), in: Capsule())
            .overlay(Capsule().stroke(Color.white.opacity(0.22), lineWidth: 2))

            Text(line1)
                .font(.system(size: size, weight: .heavy))
                .tracking(-1.5)
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.top, 44)

            HStack(spacing: 0) {
                if !prefix.isEmpty { Text(prefix).foregroundStyle(.white) }
                Text(highlight)
                    .foregroundStyle(Pop.markerText)
                    .padding(.horizontal, 26).padding(.vertical, 2)
                    .background(
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .fill(Pop.marker)
                            .rotationEffect(.degrees(-2))
                            .compositingGroup().shadow(color: Color.black.opacity(0.25), radius: 18, y: 10)
                    )
                if !suffix.isEmpty { Text(suffix).foregroundStyle(.white) }
            }
            .font(.system(size: size, weight: .heavy))
            .tracking(-1.5)
            .lineLimit(1).minimumScaleFactor(0.6)
            .padding(.top, 10)

            Text(subtitle)
                .font(.system(size: 46, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.85))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 1100)
                .padding(.top, 34)
        }
        .frame(width: Shot.width)
    }
}

// MARK: - Stickers

enum StickerStyle {
    case white, yellow, violet

    var background: Color {
        switch self {
        case .white: return .white
        case .yellow: return Pop.marker
        case .violet: return Ink.violet
        }
    }

    var foreground: Color {
        switch self {
        case .white: return Ink.paperText
        case .yellow: return Pop.markerText
        case .violet: return .white
        }
    }

    var icon: Color { self == .white ? Ink.violet : foreground }
}

struct Sticker: View {
    let text: String
    var symbol: String? = nil
    var emoji: String? = nil
    var style: StickerStyle = .white
    var angle: Double = 0
    var size: CGFloat = 40

    var body: some View {
        HStack(spacing: size * 0.35) {
            if let emoji { Text(emoji).font(.system(size: size * 1.05)) }
            if let symbol {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.9, weight: .bold))
                    .foregroundStyle(style.icon)
            }
            Text(text)
                .font(.system(size: size, weight: .heavy))
                .foregroundStyle(style.foreground)
        }
        .padding(.horizontal, size * 0.8).padding(.vertical, size * 0.5)
        .background(style.background, in: Capsule())
        .compositingGroup().shadow(color: Color.black.opacity(0.28), radius: 26, y: 14)
        .rotationEffect(.degrees(angle))
        .fixedSize()
    }
}

/// A white floating card with a big soft shadow.
struct FloatCard<Content: View>: View {
    var angle: Double = 0
    var width: CGFloat = 900
    var padding: CGFloat = 40
    var fill: Color = .white
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(width: width, alignment: .leading)
            .background(fill, in: RoundedRectangle(cornerRadius: 46, style: .continuous))
            .compositingGroup().shadow(color: Color.black.opacity(0.30), radius: 40, y: 22)
            .rotationEffect(.degrees(angle))
    }
}

/// Places a view's centre at canvas coordinates.
extension View {
    func at(_ x: CGFloat, _ y: CGFloat) -> some View { position(x: x, y: y) }
}

/// Whole-canvas wrapper: background, then content laid out in canvas points.
struct Poster<Content: View>: View {
    let theme: PosterTheme
    @ViewBuilder var content: Content

    var body: some View {
        ZStack(alignment: .topLeading) {
            PosterBackground(theme: theme)
            content
        }
        .frame(width: Shot.width, height: Shot.height, alignment: .topLeading)
        .clipped()
    }
}

// MARK: - Phone

/// The phone used on posters: a 390 × 844 screen in a black frame with a
/// white rim glow so it lifts off coloured backgrounds.
struct PosterPhone<Screen: View>: View {
    var scale: CGFloat = 2.4
    @ViewBuilder var screen: Screen

    var body: some View {
        screen
            .frame(width: 390, height: 844)
            .background(Ink.paper)
            .clipShape(RoundedRectangle(cornerRadius: 50, style: .continuous))
            .padding(12)
            .background(Color(hex: 0x0B0914), in: RoundedRectangle(cornerRadius: 60, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 60, style: .continuous).stroke(Color.white.opacity(0.35), lineWidth: 2))
            .compositingGroup().shadow(color: Color.black.opacity(0.45), radius: 40, y: 30)
            .scaleEffect(scale, anchor: .topLeading)
            .frame(width: 414 * scale, height: 868 * scale, alignment: .topLeading)
    }
}

/// A real app screen cropped from an earlier screenshot (Marketing/AppStore/Assets).
struct AssetScreen: View {
    let file: String

    var body: some View {
        if let image = AssetScreen.load(file) {
            Image(nsImage: image).resizable().interpolation(.high).frame(width: 390, height: 844)
        } else {
            Color.red.frame(width: 390, height: 844)
        }
    }

    static var folder = URL(fileURLWithPath: "Marketing/AppStore/Assets")

    static func load(_ file: String) -> NSImage? {
        NSImage(contentsOf: folder.appendingPathComponent(file))
    }
}

// MARK: - Keyboard (Typing + AI), iPhone points, 390 wide

struct PosterKeyboard: View {
    /// Status shown in the strip, e.g. "To English applied".
    var applied: String

    private let unit: CGFloat = 33.4
    private let gap: CGFloat = 5.5

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                Label(applied, systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: 0x15803D))
                    .lineLimit(1)
                Spacer(minLength: 4)
                Label("Undo", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).frame(height: 30)
                    .background(Ink.violet, in: Capsule())
                Image(systemName: "sparkles")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 30)
                    .background(Ink.violet, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            .padding(.horizontal, 8)
            .frame(height: 36)
            row("qwertyuiop")
            row("asdfghjkl")
            HStack(spacing: gap) {
                key(symbol: "shift", width: unit * 1.3)
                ForEach(Array("zxcvbnm").map(String.init), id: \.self) { letter($0) }
                key(symbol: "delete.left", width: unit * 1.3)
            }
            HStack(spacing: gap) {
                key(label: "123", width: unit * 2.3)
                Text("space").font(.system(size: 15)).foregroundStyle(Ink.paperMuted)
                    .frame(width: unit * 5.2, height: 42)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                key(label: "return", width: unit * 2.3)
            }
            Capsule().fill(Ink.paperText.opacity(0.85)).frame(width: 130, height: 5).padding(.top, 4)
        }
        .padding(.top, 6).padding(.bottom, 8)
        .frame(width: 390)
        .background(Color(hex: 0xE4E0EE))
    }

    private func row(_ letters: String) -> some View {
        HStack(spacing: gap) { ForEach(Array(letters).map(String.init), id: \.self) { letter($0) } }
    }

    private func letter(_ value: String) -> some View {
        Text(value).font(.system(size: 21)).foregroundStyle(Ink.paperText)
            .frame(width: unit, height: 42)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            .compositingGroup().shadow(color: Color.black.opacity(0.18), radius: 0, y: 1)
    }

    private func key(symbol: String? = nil, label: String? = nil, width: CGFloat) -> some View {
        Group {
            if let symbol { Image(systemName: symbol).font(.system(size: 17)) }
            if let label { Text(label).font(.system(size: 15)) }
        }
        .foregroundStyle(Ink.paperText)
        .frame(width: width, height: 42)
        .background(Color(hex: 0xC9C4D6), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
    }
}

/// Chat + field + keyboard screen used by the hero and one-tap posters.
struct ChatKeyboardScreen: View {
    var name = "Manager"
    let messages: [(String, Bool)]
    let field: String
    let applied: String

    var body: some View {
        VStack(spacing: 0) {
            ShotStatusBar()
            ShotChatHeader(name: name)
            VStack(spacing: 8) {
                Spacer(minLength: 0)
                ForEach(Array(messages.enumerated()), id: \.offset) { _, m in
                    ShotBubble(text: m.0, outgoing: m.1)
                }
            }
            .padding(14)
            HStack(alignment: .bottom, spacing: 8) {
                HStack(alignment: .bottom) {
                    Text(field)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(Ink.paperText)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Rectangle().fill(Ink.violet).frame(width: 2, height: 20)
                }
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Ink.violet.opacity(0.5), lineWidth: 1.5))
                Image(systemName: "arrow.up.circle.fill").font(.system(size: 32)).foregroundStyle(Ink.violet)
            }
            .padding(.horizontal, 12).padding(.bottom, 10)
            PosterKeyboard(applied: applied)
        }
    }
}
