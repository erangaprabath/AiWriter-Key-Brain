//
//  SlidesTone.swift
//  Key Brain — "Sound right every time" photo slideshow, English account
//
//  For native English speakers: they don't need To English, they need the
//  message to come out right. Grammar, tone and "sounds like a robot".
//
//    1  hook: why do I sound so rude? (your sent message)
//    2  typos after sending → Fix Grammar
//    3  too blunt for the boss → 👔 Formal
//    4  too stiff for the group chat → 😊 Friendly
//    5  sounds like a robot wrote it → ✍️ Humanize
//    6  Sound right every time + coming soon
//
//  The tools and tones are the app's real ones (RefineMode). The rewrites are
//  written examples of what each does; check them in the app before posting.
//  Backgrounds are calm scenes drawn in code (CalmScene): no people, no stock photos.
//
//  Use:  render slides tone-en <folder>   (run from the project folder)
//

import SwiftUI
import AppKit

enum SlidesTone {
    static func slides(for id: String) -> [AnyView]? {
        guard id == "tone-en" else { return nil }
        return [
            AnyView(hook()),
            AnyView(fix(scene: .dawn, top: "Typos you spot right after hitting send 🙃", tag: "Tap ✓ Fix Grammar",
                        typed: "your welcome, see you their at 3", tool: "Fix Grammar",
                        result: "You're welcome, see you there at 3.")),
            AnyView(fix(scene: .sea, top: "Too blunt for your boss? 😳", tag: "Tap 👔 Formal",
                        typed: "need the report today", tool: "Formal",
                        result: "Could you please send me the report by the end of today?")),
            AnyView(fix(scene: .meadow, top: "Too stiff for the group chat? 🥶", tag: "Tap 😊 Friendly",
                        typed: "I am unable to attend on Saturday.", tool: "Friendly",
                        result: "Sorry, I can't make it on Saturday! 😊")),
            AnyView(fix(scene: .dusk, top: "Sounds like a robot wrote it? 🤖", tag: "Tap ✍️ Humanize",
                        typed: "I hope this message finds you well. I am writing to inform you that I will be late.",
                        tool: "Humanize", result: "Hey! Quick heads-up, I'm running a bit late.")),
            AnyView(end()),
        ]
    }

    private static let red = Color(hex: 0xFE2C55)

    private static func top<V: View>(y: CGFloat = 340, @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 16) { content() }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: y)
    }

    /// Your own sent message (blue), like a cropped chat screenshot.
    private static func sentSticker(_ text: String) -> some View {
        VStack(alignment: .trailing, spacing: 10) {
            Text(text)
                .font(.system(size: 46, weight: .medium))
                .foregroundStyle(.white)
                .padding(.horizontal, 32).padding(.vertical, 22)
                .background(Color(hex: 0x007AFF), in: RoundedRectangle(cornerRadius: 34, style: .continuous))
            Text("Delivered")
                .font(.system(size: 26, weight: .semibold))
                .foregroundStyle(Color(hex: 0x8E8E93))
        }
        .padding(26)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
    }

    static func hook() -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .mist)
            top(y: 360) { SlidesQuiz.box("Reread my message…\nwhy do I sound so rude? 😬", size: 66) }
            sentSticker("Need the report today.")
                .rotationEffect(.degrees(-2))
                .position(x: Canvas.safe.midX + 80, y: 1260)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func fix(scene: CalmScene.Style, top text: String, tag: String, typed: String, tool: String, result: String) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: scene)
            top(y: 340) {
                SlidesQuiz.box(text, size: 60)
                SlidesQuiz.box(tag, size: 48, fill: Ink.violet, ink: .white)
            }
            SlidesTalk.typedCard(label: "You type", typed: typed, result: result,
                                 resultLabel: "Key Brain · \(tool)", good: true)
                .position(x: Canvas.safe.midX, y: 1170)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func end() -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .night)
            top(y: 330) { SlidesQuiz.box("Type it once.\nSound right every time ✨", size: 64) }
            VStack(spacing: 22) {
                SlidesQuiz.box("Fix Grammar · Formal · Friendly · Humanize, right in your keyboard", size: 40)
                HStack(spacing: 20) {
                    BrandMark(size: 96)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Key Brain").font(.system(size: 54, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                        Text("AI keyboard for iPhone").font(.system(size: 30, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(.horizontal, 30).padding(.vertical, 18)
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                SlidesQuiz.box("Coming soon to iPhone 🔔 Follow for launch day", size: 46, fill: red, ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1240)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}

// MARK: - Calm backgrounds

/// A quiet landscape drawn in code: a soft sky, a glowing sun or moon, and
/// layered hills or waves. Calm and uncluttered so the text boxes read.
struct CalmScene: View {
    enum Style { case dawn, sea, meadow, dusk, mist, night }
    let style: Style

    private var palette: (sky: [Color], glow: Color, layers: [Color], stars: Bool) {
        switch style {
        case .dawn:   return ([Color(hex: 0xFBD3C1), Color(hex: 0xF6B4B8), Color(hex: 0xC9B6E4)], Color(hex: 0xFFF1D6),
                              [Color(hex: 0xB9A3D9), Color(hex: 0x9A86C8), Color(hex: 0x7A68B0)], false)
        case .sea:    return ([Color(hex: 0xBFE3F2), Color(hex: 0xDCEFF5), Color(hex: 0xF6EEDD)], Color(hex: 0xFFFFFF),
                              [Color(hex: 0x8CC7DB), Color(hex: 0x5FA9C6), Color(hex: 0x3D86A8)], false)
        case .meadow: return ([Color(hex: 0xDDEFE3), Color(hex: 0xEEF5E4), Color(hex: 0xFAF6E8)], Color(hex: 0xFFF6D8),
                              [Color(hex: 0xA9D3B0), Color(hex: 0x7FB88E), Color(hex: 0x5A9A70)], false)
        case .dusk:   return ([Color(hex: 0x3B3A78), Color(hex: 0x8C5C9E), Color(hex: 0xF2A38A)], Color(hex: 0xFFD9A8),
                              [Color(hex: 0x6B4E8E), Color(hex: 0x4A3A74), Color(hex: 0x2E2654)], false)
        case .mist:   return ([Color(hex: 0xE6E9F2), Color(hex: 0xD8DDEA), Color(hex: 0xCBD2E3)], Color(hex: 0xFFFFFF),
                              [Color(hex: 0xB4BDD3), Color(hex: 0x98A3BF), Color(hex: 0x7C88A8)], false)
        case .night:  return ([Color(hex: 0x12132E), Color(hex: 0x24205A), Color(hex: 0x3E2F7A)], Color(hex: 0xE9E4FF),
                              [Color(hex: 0x2C2760), Color(hex: 0x211D4C), Color(hex: 0x16143A)], true)
        }
    }

    var body: some View {
        let p = palette
        ZStack {
            LinearGradient(colors: p.sky, startPoint: .top, endPoint: .bottom)
            if p.stars {
                SwiftUI.Canvas { ctx, size in
                    var seed: UInt64 = 7
                    func next() -> CGFloat { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return CGFloat(seed >> 33) / CGFloat(1 << 31) }
                    for _ in 0..<90 {
                        let r = 1.5 + next() * 3
                        let rect = CGRect(x: next() * size.width, y: next() * size.height * 0.55, width: r, height: r)
                        ctx.fill(Path(ellipseIn: rect), with: .color(.white.opacity(0.35 + next() * 0.5)))
                    }
                }
            }
            // Sun or moon, with a wide soft glow.
            Circle().fill(p.glow).frame(width: 900).blur(radius: 160).opacity(0.7).position(x: 720, y: 820)
            Circle().fill(p.glow).frame(width: 230).position(x: 720, y: 820).opacity(0.95)
            // Hills / waves, back to front.
            ForEach(Array(p.layers.enumerated()), id: \.offset) { i, color in
                Hills(baseline: 0.66 + CGFloat(i) * 0.09, amplitude: 70 - CGFloat(i) * 12,
                      waves: 1.3 + CGFloat(i) * 0.6, phase: CGFloat(i) * 1.7)
                    .fill(color)
                    .blur(radius: i == 0 ? 6 : 0)
            }
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}

/// A smooth row of hills across the bottom of the canvas.
private struct Hills: Shape {
    let baseline: CGFloat   // 0…1 of the height
    let amplitude: CGFloat
    let waves: CGFloat
    let phase: CGFloat

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let y0 = rect.height * baseline
        path.move(to: CGPoint(x: 0, y: rect.height))
        for x in stride(from: 0, through: rect.width, by: 8) {
            let t = x / rect.width * .pi * 2 * waves + phase
            path.addLine(to: CGPoint(x: x, y: y0 + sin(t) * amplitude + sin(t * 2.3) * amplitude * 0.3))
        }
        path.addLine(to: CGPoint(x: rect.width, y: rect.height))
        path.closeSubpath()
        return path
    }
}
