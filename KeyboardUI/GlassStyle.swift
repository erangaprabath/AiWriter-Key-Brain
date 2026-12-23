//
//  GlassStyle.swift
//  AiWriter — KeyboardUI
//
//  The app's look: soft drifting color, see-through white cards, ink pill
//  buttons, and headlines with one word in an italic serif. The keyboard keeps
//  its own colors (KeyboardPalette).
//

import SwiftUI
import UIKit

// MARK: - Card colors

enum Glass {
    /// See-through white over the soft color; solid when Reduce Transparency is on.
    static var fill: Color {
        UIAccessibility.isReduceTransparencyEnabled ? .white : .white.opacity(0.62)
    }
    /// The bright edge around a card.
    static let stroke = Color.white.opacity(0.95)

    static let cardRadius: CGFloat = 24
    static let tileRadius: CGFloat = 18
}

extension View {
    /// A glass card behind this view.
    func glassCard(radius: CGFloat = Glass.cardRadius) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        return background(Glass.fill, in: shape)
            .overlay(shape.stroke(Glass.stroke, lineWidth: 1))
    }
}

// MARK: - Backdrop

/// Soft blue, pink and lilac behind every screen. It drifts slowly where
/// `isAnimated` is on (Welcome and Write), never with Reduce Motion.
struct GlassBackdrop: View {
    var isAnimated = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var drifts = false

    private static let base = Color(hex: 0xF0F0F6)

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                Self.base
                if !reduceTransparency {
                    blob(0xC6D8FF, width: w * 1.7, x: drifts ? -0.34 * w : -0.48 * w, y: drifts ? -0.40 * h : -0.46 * h)
                    blob(0xF6CDEA, width: w * 1.5, x: drifts ? 0.40 * w : 0.56 * w, y: drifts ? -0.22 * h : -0.32 * h)
                    blob(0xDBD0FF, width: w * 1.4, x: drifts ? -0.36 * w : -0.58 * w, y: drifts ? 0.16 * h : 0.06 * h)
                    blob(0xD3DEFF, width: w * 1.7, x: drifts ? 0.44 * w : 0.30 * w, y: drifts ? 0.40 * h : 0.48 * h)
                }
            }
            .frame(width: w, height: h)
            .clipped()
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
        .onAppear {
            guard isAnimated, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 9).repeatForever(autoreverses: true)) { drifts = true }
        }
    }

    private func blob(_ color: UInt, width: CGFloat, x: CGFloat, y: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [Color(hex: color), Color(hex: color, alpha: 0)],
                                 center: .center, startRadius: 0, endRadius: width / 2))
            .frame(width: width, height: width)
            .offset(x: x, y: y)
    }
}

// MARK: - Headlines

/// A headline whose last word is in an italic serif: "Your words, only *better*".
/// Languages without an italic (Arabic, Japanese…) get it in one font.
struct EmphasizedTitle: View {
    let text: String
    var size: CGFloat = 34
    var style: Font.TextStyle = .largeTitle

    init(_ text: String, size: CGFloat = 34, style: Font.TextStyle = .largeTitle) {
        self.text = text
        self.size = size
        self.style = style
    }

    var body: some View {
        Text(styled)
            .tracking(-size * 0.015)
            .foregroundStyle(Theme.textPrimary)
            .accessibilityLabel(Text(verbatim: text))
            .accessibilityAddTraits(.isHeader)
    }

    private var styled: AttributedString {
        var result = AttributedString(text)
        result.font = BrandFont.wordmark(size: size, relativeTo: style)
        if let range = Self.lastWord(in: text), let styledRange = Range(range, in: result) {
            result[styledRange].font = .system(style, design: .serif, weight: .medium).italic()
        }
        return result
    }

    /// The last word with its punctuation, for text in Latin letters.
    static func lastWord(in text: String) -> Range<String.Index>? {
        guard text.unicodeScalars.allSatisfy({ !$0.properties.isAlphabetic || $0.value < 0x0250 }) else { return nil }
        var start = text.endIndex
        var hasLetter = false
        while start > text.startIndex {
            let previous = text.index(before: start)
            // French puts a space before "?": keep going until there's a letter.
            if text[previous].isWhitespace && hasLetter { break }
            if text[previous].isLetter || text[previous].isNumber { hasLetter = true }
            start = previous
        }
        return hasLetter ? start..<text.endIndex : nil
    }
}

// MARK: - Pill button

/// Ink pill: shrinks a little when pressed, with a light tap.
struct PillButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.965 : 1)
            .opacity(isEnabled ? (configuration.isPressed ? 0.9 : 1) : 0.45)
            .animation(.spring(response: 0.25, dampingFraction: 0.65), value: configuration.isPressed)
            .sensoryFeedback(.impact(weight: .light), trigger: configuration.isPressed) { _, isDown in isDown }
    }
}
