//
//  PostersB.swift
//  Key Brain — App Store screenshot renderer (bold style, 6 to 10)
//

import SwiftUI

// MARK: - 06 Switch AI

struct SwitchAIPoster: View {
    var body: some View {
        Poster(theme: .violet) {
            HeadlineAndPhone(headline: headline("switch")) {
                captured("switch")
            }
            Sticker(text: "Key Brain AI", symbol: "sparkles", style: .violet, angle: -6, size: 40).at(400, 1100)
            Sticker(text: "Gemini", symbol: "sparkle", style: .white, angle: 5, size: 40).at(960, 1200)
            Sticker(text: "ChatGPT", symbol: "bubble.left.fill", style: .yellow, angle: -4, size: 40).at(470, 1330)
        }
    }
}

// MARK: - 07 Tones

struct TonesPoster: View {
    /// Each tone and how it rewrites the same message (in English: that's
    /// what Key Brain writes, whatever the poster language).
    private let tones: [(RefineMode, String)] = [
        (.formal, "Would it be possible to move our call to Friday?"),
        (.friendly, "Hey! Would Friday work better for our call? Totally fine either way."),
        (.confident, "Let's move our call to Friday. That works best for me."),
        (.casual, "Can we push the call to Friday?"),
        (.romantic, "Could we move our call to Friday? I can't wait to hear your voice.")
    ]

    var body: some View {
        Poster(theme: .dark) {
            VStack(spacing: 0) {
                headline("tones").padding(.top, 130)
                FloatCard(angle: 0, width: 1060, padding: 34) {
                    VStack(alignment: .leading, spacing: 10) {
                        Label(T("You wrote"), systemImage: "pencil")
                            .font(.system(size: 32, weight: .heavy)).foregroundStyle(Ink.violet)
                        Text("can we move the call to friday?")
                            .font(.system(size: 50, weight: .bold)).foregroundStyle(Ink.paperText)
                    }
                }
                .padding(.top, 90)
                Spacer(minLength: 40)
                VStack(spacing: 44) {
                    ForEach(Array(tones.enumerated()), id: \.offset) { index, tone in
                        toneCard(tone.0, tone.1)
                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -1.5 : 1.5))
                            .offset(x: index.isMultiple(of: 2) ? -24 : 24)
                    }
                }
                .padding(.top, 50)
                HStack(spacing: 18) {
                    ToolSticker(mode: .relaxed, size: 32)
                    ToolSticker(mode: .direct, size: 32)
                    ToolSticker(mode: .worried, size: 32)
                }
                .padding(.top, 70)
                Spacer(minLength: 0).frame(height: 190)
            }
            .frame(width: Shot.width, height: Shot.height)
        }
    }

    private func toneCard(_ mode: RefineMode, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 12) {
                ToolIcon(mode: mode, size: 44)
                Text(T(mode.title)).font(.system(size: 34, weight: .heavy)).foregroundStyle(mode.iconTint(dark: false))
            }
            .padding(.leading, 14).padding(.trailing, 26).frame(height: 66)
            .background(mode.iconTint(dark: false).opacity(0.12), in: Capsule())
            Text(text)
                .font(.system(size: 48, weight: .bold))
                .foregroundStyle(Ink.paperText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(38)
        .frame(width: 1100, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
        .compositingGroup().shadow(color: Color.black.opacity(0.25), radius: 30, y: 16)
    }
}

// MARK: - 08 Tools

struct ToolsPoster: View {
    var body: some View {
        Poster(theme: .violet) {
            VStack(spacing: 0) {
                headline("tools").padding(.top, 130)
                HStack(spacing: 16) {
                    ToolSticker(mode: .grammar, yellow: true, angle: -4, size: 32)
                    ToolSticker(mode: .translate, angle: 3, size: 32)
                    ToolSticker(mode: .explain, angle: -3, size: 32)
                }
                .padding(.top, 50)
                PosterPhone(scale: 2.3) { captured("tools") }
                    .padding(.top, 50)
            }
            .frame(width: Shot.width)
            .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - 09 Humanize

struct HumanizePoster: View {
    var body: some View {
        Poster(theme: .dark) {
            VStack(spacing: 0) {
                headline("humanize").padding(.top, 130)
                Spacer(minLength: 60)
                FloatCard(angle: -2, width: 1100, padding: 52) {
                    VStack(alignment: .leading, spacing: 20) {
                        Label(T("Sounds like AI"), systemImage: "cpu")
                            .font(.system(size: 36, weight: .heavy))
                            .foregroundStyle(Ink.paperText)
                        Text("In today's fast-paced world, it is important to note that effective communication plays a crucial role in achieving success.")
                            .font(.system(size: 52, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x2A2540))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                Spacer(minLength: 40)
                ToolSticker(mode: .humanize, yellow: true, size: 46)
                Image(systemName: "arrow.down")
                    .font(.system(size: 70, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.top, 28)
                Spacer(minLength: 40)
                FloatCard(angle: 2, width: 1100, padding: 52) {
                    VStack(alignment: .leading, spacing: 20) {
                        Label(T("Sounds like you"), systemImage: "face.smiling.inverse")
                            .font(.system(size: 36, weight: .heavy))
                            .foregroundStyle(Ink.violet)
                        Text("Honestly, being able to communicate clearly is a big part of getting things done, especially when everything moves this fast.")
                            .font(.system(size: 60, weight: .bold))
                            .foregroundStyle(Ink.paperText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .overlay(RoundedRectangle(cornerRadius: 46, style: .continuous).stroke(Ink.violetBright, lineWidth: 6).rotationEffect(.degrees(2)))
                Spacer(minLength: 60)
                HStack(spacing: 18) {
                    Sticker(text: T("Everyday words"), symbol: "text.bubble.fill", style: .white, size: 36)
                    Sticker(text: T("Same meaning"), symbol: "checkmark", style: .white, size: 36)
                }
                Spacer(minLength: 0).frame(height: 170)
            }
            .frame(width: Shot.width, height: Shot.height)
        }
    }
}

// MARK: - 10 Setup

struct SetupPoster: View {
    var body: some View {
        Poster(theme: .violet) {
            VStack(spacing: 0) {
                headline("setup").padding(.top, 130)
                VStack(spacing: 22) {
                    step(1, T("Add the keyboard")).offset(x: -90)
                    step(2, T("Allow Full Access")).offset(x: 90)
                    step(3, T("Tap 🌐 and type")).offset(x: -60)
                }
                .padding(.top, 60)
                PosterPhone(scale: 2.4) { captured("setup") }
                    .padding(.top, 70)
            }
            .frame(width: Shot.width)
            .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func step(_ number: Int, _ text: String) -> some View {
        HStack(spacing: 18) {
            Text("\(number)")
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(Pop.markerText)
                .frame(width: 76, height: 76)
                .background(Pop.marker, in: Circle())
            Text(text)
                .font(.system(size: 42, weight: .heavy))
                .foregroundStyle(Ink.paperText)
        }
        .padding(.leading, 14).padding(.trailing, 36).padding(.vertical, 14)
        .background(Color.white, in: Capsule())
        .compositingGroup().shadow(color: Color.black.opacity(0.3), radius: 26, y: 14)
        .rotationEffect(.degrees(number == 2 ? 4 : -4))
        .fixedSize()
    }
}
