//
//  PostersA.swift
//  Key Brain — App Store screenshot renderer (bold style, 1 to 5)
//
//  Phones show real app screens captured in the poster's language
//  (Marketing/AppStore/capture.sh → Assets/<lang>/<scene>.png).
//

import SwiftUI

/// The headline for a poster, in the poster language.
func headline(_ id: String, size: CGFloat = 116) -> PosterHeadline {
    let copy = Marketing.headline(id)
    return PosterHeadline(line1: copy.line1, prefix: copy.prefix, highlight: copy.highlight,
                          suffix: copy.suffix, subtitle: copy.subtitle, size: size)
}

/// A real app screen captured for this poster language.
func captured(_ scene: String) -> AssetScreen {
    AssetScreen(file: "\(PosterLanguage.code)/\(scene).png")
}

/// Headline at the top, phone below it, both centred.
struct HeadlineAndPhone<Screen: View>: View {
    let headline: PosterHeadline
    var phoneTop: CGFloat = 70
    var scale: CGFloat = 2.35
    @ViewBuilder var screen: Screen

    var body: some View {
        VStack(spacing: 0) {
            headline.padding(.top, 130)
            PosterPhone(scale: scale) { screen }
                .padding(.top, phoneTop)
        }
        .frame(width: Shot.width)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A sticker with a tool's own icon and name.
struct ToolSticker: View {
    let mode: RefineMode
    var yellow = false
    var angle: Double = 0
    var size: CGFloat = 38

    var body: some View {
        HStack(spacing: size * 0.3) {
            ToolIcon(mode: mode, size: size * 1.2)
            Text(T(mode.title))
                .font(.system(size: size, weight: .heavy))
                .foregroundStyle(Ink.paperText)
        }
        .padding(.horizontal, size * 0.7).padding(.vertical, size * 0.42)
        .background(yellow ? Pop.marker : .white, in: Capsule())
        .compositingGroup().shadow(color: Color.black.opacity(0.28), radius: 26, y: 14)
        .rotationEffect(.degrees(angle))
        .fixedSize()
    }
}

// MARK: - 01 Hero

struct HeroPoster: View {
    var body: some View {
        Poster(theme: .dark) {
            HeadlineAndPhone(headline: headline("hero", size: 104), phoneTop: 150) {
                captured("hero")
            }
            typedCard.at(560, 850)
            Sticker(text: T("Perfect English"), symbol: "checkmark.seal.fill", style: .yellow, angle: 4, size: 42).at(960, 1420)
            Sticker(text: T("9+ languages"), symbol: "globe", style: .violet, angle: -6, size: 40).at(330, 1260)
        }
    }

    private var typedCard: some View {
        FloatCard(angle: -3, width: 880, padding: 34) {
            VStack(alignment: .leading, spacing: 12) {
                Label(T("You type"), systemImage: "keyboard")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(Ink.violet)
                Text(Marketing.heroTyped)
                    .font(.system(size: 46, weight: .semibold))
                    .foregroundStyle(Ink.paperText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .overlay(alignment: .bottom) {
            Image(systemName: "arrow.down")
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(Pop.markerText)
                .frame(width: 96, height: 96)
                .background(Pop.marker, in: Circle())
                .compositingGroup().shadow(color: .black.opacity(0.3), radius: 16, y: 8)
                .offset(y: 64)
        }
    }
}

// MARK: - 02 Languages

struct LanguagesPoster: View {
    private let codes = ["Sinhala": "si", "Hindi": "hi", "Tamil": "ta", "Urdu": "ur", "Bengali": "bn",
                         "Malayalam": "ml", "Nepali": "ne", "Arabic": "ar", "Japanese": "ja"]

    var body: some View {
        Poster(theme: .violet) {
            VStack(spacing: 0) {
                headline("languages").padding(.top, 130)
                VStack(spacing: 30) {
                    ForEach(Array(LanguagesShot.examples.enumerated()), id: \.offset) { index, example in
                        row(example)
                            .rotationEffect(.degrees(index.isMultiple(of: 2) ? -1.2 : 1.2))
                            .offset(x: index.isMultiple(of: 2) ? -18 : 18)
                    }
                }
                .padding(.top, 70)
            }
            .frame(width: Shot.width)
            Sticker(text: T("and many more"), emoji: "🌍", style: .yellow, angle: -4, size: 42).at(660, 2725)
        }
    }

    private func row(_ example: (String, String, String)) -> some View {
        HStack(spacing: 26) {
            Text(Marketing.languageName(codes[example.0] ?? "", english: example.0))
                .font(.system(size: 30, weight: .heavy))
                .foregroundStyle(.white)
                .lineLimit(1).minimumScaleFactor(0.6)
                .padding(.horizontal, 10)
                .frame(width: 210, height: 64)
                .background(Ink.violet, in: Capsule())
            VStack(alignment: .leading, spacing: 8) {
                Text(example.1)
                    .font(.system(size: 36, weight: .semibold))
                    .foregroundStyle(Color(hex: 0x3A3550))
                    .lineLimit(1).minimumScaleFactor(0.7)
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.system(size: 30, weight: .heavy))
                        .foregroundStyle(Ink.violet)
                    Text(example.2)
                        .font(.system(size: 44, weight: .heavy))
                        .foregroundStyle(Ink.paperText)
                        .lineLimit(1).minimumScaleFactor(0.7)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 30).padding(.vertical, 32)
        .frame(width: 1180)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .compositingGroup().shadow(color: Color.black.opacity(0.22), radius: 26, y: 14)
    }
}

// MARK: - 03 One tap

struct OneTapPoster: View {
    var body: some View {
        Poster(theme: .dark) {
            HeadlineAndPhone(headline: headline("onetap"), phoneTop: 150) {
                captured("onetap")
            }
            beforeCard.at(600, 850)
            Sticker(text: T("After"), symbol: "checkmark.circle.fill", style: .white, angle: 5, size: 42).at(990, 1430)
            Sticker(text: T("Undo anytime"), symbol: "arrow.uturn.backward", style: .white, angle: -5, size: 38).at(360, 1260)
        }
    }

    private var beforeCard: some View {
        FloatCard(angle: -3, width: 860, padding: 34) {
            VStack(alignment: .leading, spacing: 12) {
                Label(T("Before"), systemImage: "xmark.circle.fill")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundStyle(Ink.violet)
                Text("hey can u send me the report by tmrw")
                    .font(.system(size: 50, weight: .bold))
                    .foregroundStyle(Ink.paperText)
            }
        }
        .overlay(alignment: .bottom) {
            ToolIcon(mode: .improve, size: 52, color: Pop.markerText)
                .frame(width: 96, height: 96)
                .background(Pop.marker, in: Circle())
                .compositingGroup().shadow(color: .black.opacity(0.3), radius: 16, y: 8)
                .offset(y: 64)
        }
    }
}

// MARK: - 04 Replies

struct RepliesPoster: View {
    var body: some View {
        Poster(theme: .violet) {
            HeadlineAndPhone(headline: headline("replies")) {
                captured("replies")
            }
            Sticker(text: T("3 replies, 1 tap"), symbol: "bolt.fill", style: .yellow, angle: -5, size: 42).at(400, 1180)
            Sticker(text: T("Any chat app"), symbol: "bubble.left.and.bubble.right.fill", style: .white, angle: 5, size: 38).at(960, 1060)
        }
    }
}

// MARK: - 05 Own AI key

struct OwnKeyPoster: View {
    var body: some View {
        Poster(theme: .dark) {
            HeadlineAndPhone(headline: headline("ownkey")) {
                OwnKeyShot().screen
            }
            Sticker(text: "Gemini + ChatGPT", symbol: "sparkle", style: .yellow, angle: 5, size: 38).at(930, 935)
            Sticker(text: T("Stays on your iPhone"), symbol: "lock.fill", style: .white, angle: -4, size: 40).at(660, 2700)
        }
    }
}
