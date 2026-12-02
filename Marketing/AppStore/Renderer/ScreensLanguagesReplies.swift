//
//  ScreensLanguagesReplies.swift
//  Key Brain — App Store screenshot renderer
//
//  Example phrases (typed in English letters → English):
//    Sinhala   mata heta office enna bæ              → I can't come to the office tomorrow.
//    Hindi     kal milte hain, late mat hona         → See you tomorrow, don't be late.
//    Tamil     naan konjam late-aa varuven           → I'll be a little late.
//    Urdu      main thori der mein pohanch raha hoon → I'll be there in a little while.
//    Bengali   tomar sathe pore kotha bolbo          → I'll talk to you later.
//    Malayalam ningal evide aanu?                    → Where are you?
//    Nepali    khana khanu bhayo?                    → Have you eaten?
//    Arabic    shukran kteer 3al mosa3de             → Thank you so much for the help.
//    Japanese  ashita ikenai, gomen ne               → Sorry, I can't go tomorrow.
//

import SwiftUI

// MARK: - Languages → English

struct LanguagesShot: View {
    static let examples: [(String, String, String)] = [
        ("Sinhala", "mata heta office enna bæ", "I can't come to the office tomorrow."),
        ("Hindi", "kal milte hain, late mat hona", "See you tomorrow, don't be late."),
        ("Tamil", "naan konjam late-aa varuven", "I'll be a little late."),
        ("Urdu", "main thori der mein pohanch raha hoon", "I'll be there in a little while."),
        ("Bengali", "tomar sathe pore kotha bolbo", "I'll talk to you later."),
        ("Malayalam", "ningal evide aanu?", "Where are you?"),
        ("Nepali", "khana khanu bhayo?", "Have you eaten?"),
        ("Arabic", "shukran kteer 3al mosa3de", "Thank you so much for the help."),
        ("Japanese", "ashita ikenai, gomen ne", "Sorry, I can't go tomorrow.")
    ]

    var body: some View {
        ZStack(alignment: .top) {
            ShotBackground(dark: false)
            VStack(spacing: 0) {
                ShotHeader(line1: "Works the way you", line2: "really type",
                           subtitle: "Type your language in English letters. Get natural English back.", dark: false)
                VStack(spacing: 24) {
                    ForEach(Self.examples, id: \.0) { example in
                        row(example)
                    }
                }
                .padding(.top, 76)
                HStack(spacing: 18) {
                    Label("To English", systemImage: "character.book.closed")
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 36).padding(.vertical, 22)
                        .background(Ink.violet, in: Capsule())
                    Text("…and many more languages")
                        .font(.system(size: 38, weight: .semibold))
                        .foregroundStyle(Ink.paperMuted)
                }
                .padding(.top, 64)
            }
        }
        .frame(width: Shot.width, height: Shot.height)
    }

    private func row(_ example: (String, String, String)) -> some View {
        HStack(alignment: .center, spacing: 0) {
            Text(example.0)
                .font(.system(size: 33, weight: .heavy))
                .foregroundStyle(Ink.violet)
                .padding(.horizontal, 20).padding(.vertical, 12)
                .background(Color(hex: 0xF1EEFF), in: Capsule())
                .frame(width: 290, alignment: .leading)
            VStack(alignment: .leading, spacing: 10) {
                Text(example.1)
                    .font(.system(size: 39, weight: .medium))
                    .foregroundStyle(Ink.paperMuted)
                    .lineLimit(1).minimumScaleFactor(0.75)
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    Image(systemName: "arrow.turn.down.right")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundStyle(Ink.violet)
                    Text(example.2)
                        .font(.system(size: 46, weight: .bold))
                        .foregroundStyle(Ink.paperText)
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 36).padding(.vertical, 34)
        .frame(width: 1200, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 38, style: .continuous))
        .shadow(color: Color.black.opacity(0.05), radius: 20, y: 8)
    }
}

// MARK: - Reply suggestions

struct RepliesShot: View {
    static let message = "Hey! Are you coming to the office tomorrow for the review?"
    static let replies = [
        "Sorry, I can't make it tomorrow. Could we do the review online?",
        "I won't be in tomorrow, but I'm happy to join the review online.",
        "Can't come in tomorrow, sorry! Online works for me though."
    ]

    var body: some View {
        ZStack(alignment: .top) {
            ShotBackground(dark: true)
            VStack(spacing: 0) {
                ShotHeader(line1: "Reply in", line2: "perfect English",
                           subtitle: "Copy a message, tap Reply, and pick one of three ready replies.", dark: true)
                ShotPhone(scale: 2.6) { screen }
                    .padding(.top, 70)
            }
        }
        .frame(width: Shot.width, height: Shot.height, alignment: .top)
        .clipped()
    }

    var screen: some View {
        VStack(spacing: 0) {
            ShotStatusBar()
            ShotChatHeader()
            VStack(spacing: 8) {
                Spacer(minLength: 0)
                ShotBubble(text: "Morning! 👋")
                ShotBubble(text: "Morning! Did you get the slides?", outgoing: true)
                ShotBubble(text: "Yes, they look great. Thanks!")
                VStack(alignment: .leading, spacing: 6) {
                    Label("Copied", systemImage: "doc.on.doc.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 9).padding(.vertical, 4)
                        .background(Ink.violet, in: Capsule())
                    ShotBubble(text: Self.message, highlighted: true)
                }
            }
            .padding(14)
            ShotField(text: "enna bæ, online karamu")
            replyPanel
        }
    }

    private var replyPanel: some View {
        VStack(spacing: 8) {
            HStack {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left").font(.system(size: 10, weight: .bold))
                    Image(systemName: "keyboard").font(.system(size: 14))
                }
                .foregroundStyle(Ink.paperText)
                .padding(.horizontal, 10).frame(height: 28)
                .background(Color.white, in: Capsule())
                Spacer()
                ShotCategories(selected: "Reply")
            }
            HStack(spacing: 6) {
                Rectangle().fill(Ink.violet).frame(width: 3, height: 14)
                Text(Self.message).font(.system(size: 11)).foregroundStyle(Ink.paperMuted).lineLimit(1)
                Spacer(minLength: 4)
                Label("New", systemImage: "arrow.clockwise")
                    .font(.system(size: 11, weight: .bold)).foregroundStyle(Ink.violet)
            }
            ForEach(Self.replies, id: \.self) { reply in
                HStack(alignment: .top, spacing: 8) {
                    Text(reply)
                        .font(.system(size: 13))
                        .foregroundStyle(Ink.paperText)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    Image(systemName: "arrow.up.circle.fill").font(.system(size: 18)).foregroundStyle(Ink.violet)
                }
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
            Capsule().fill(Ink.paperText.opacity(0.85)).frame(width: 130, height: 5).padding(.top, 6)
        }
        .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 8)
        .background(Color(hex: 0xE9E6F1))
    }
}

/// The message field above the keyboard.
struct ShotField: View {
    let text: String
    var body: some View {
        HStack {
            Text(text).font(.system(size: 15)).foregroundStyle(Color(hex: 0x3C3850))
            Spacer()
        }
        .padding(.horizontal, 12).frame(height: 40)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(Color(hex: 0xE2DEEC), lineWidth: 1))
        .padding(.horizontal, 12).padding(.bottom, 8)
    }
}

/// "Rewrite · Tone · Reply" switcher from the keyboard's AI panel.
struct ShotCategories: View {
    let selected: String
    var body: some View {
        HStack(spacing: 2) {
            ForEach(["Rewrite", "Tone", "Reply"], id: \.self) { title in
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(title == selected ? .white : Ink.paperMuted)
                    .padding(.horizontal, 10).frame(height: 26)
                    .background(title == selected ? Ink.violet : .clear, in: Capsule())
            }
        }
        .padding(2)
        .background(Color.white, in: Capsule())
    }
}
