//
//  SlidesTalk.swift
//  Key Brain — "Type how you talk" photo slideshow (content plan C3), English account
//
//  For South Asians who write English at work: type in Singlish, Hinglish or
//  Tanglish, tap ✦ To English, send clear English.
//  Not for the English account: it's for native English speakers (see SlidesTone).
//  Keep for a later South Asian account.
//
//    1  hook: you know what to say, just not in English (boss's message)
//    2  translate apps sound like a robot (word-by-word result)
//    3  Singlish → Key Brain
//    4  Hinglish → Key Brain
//    5  Tanglish → Key Brain
//    6  Type how you talk + other languages + coming soon
//
//  The typed lines and their English are the app's own examples
//  (TypingLanguage.sample, and Episode 11's Singlish reply), so every slide
//  shows what Key Brain actually gives. Photos are Pexels (see photos/SOURCE.md),
//  used only as mood; no slide says the person uses the app.
//
//  Use:  render slides talk-en <folder>   (run from the project folder)
//

import SwiftUI
import AppKit

enum SlidesTalk {
    static func slides(for id: String) -> [AnyView]? {
        guard id == "talk-en" else { return nil }
        return [
            AnyView(hook()),
            AnyView(robot()),
            AnyView(language(photo: "15917686",
                             top: "So type it the way you talk 👇", tag: "Singlish → tap ✦ To English",
                             name: "Singlish", typed: Episode11.languages[0].reply, english: Episode11.english)),
            AnyView(language(photo: "6383268",
                             top: "Hinglish? Same thing 🙌", tag: "Hinglish → tap ✦ To English",
                             name: "Hinglish", typed: "kal milte hain, late mat hona",
                             english: "See you tomorrow, don't be late.")),
            AnyView(language(photo: "13573552",
                             top: "Tanglish too 😎", tag: "Tanglish → tap ✦ To English",
                             name: "Tanglish", typed: "naan konjam late-aa varuven, wait pannunga",
                             english: "I'll be a little late, please wait for me.")),
            AnyView(end()),
        ]
    }

    private static let red = Color(hex: 0xFE2C55)

    // MARK: - Pieces

    private static func top<V: View>(y: CGFloat = 340, @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 16) { content() }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: y)
    }

    /// The manager's message, like a cropped chat screenshot.
    private static func bossSticker(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text("M")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(Color(hex: 0x8E8E93), in: Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text("Manager").font(.system(size: 32, weight: .bold)).foregroundStyle(.black)
                    Text("online").font(.system(size: 24, weight: .semibold)).foregroundStyle(Color(hex: 0x34C759))
                }
            }
            Text(text)
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28).padding(.vertical, 20)
                .background(Color(hex: 0xE9E9EE), in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        }
        .padding(26)
        .frame(width: 720, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
    }

    /// "You type …" → result. `good` picks Key Brain's violet, otherwise a
    /// translate app's grey with a 😬.
    static func typedCard(label: String, typed: String, result: String, resultLabel: String, good: Bool) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(label)
                .font(.system(size: 30, weight: .bold)).foregroundStyle(Color(hex: 0x6E6E73))
            Text(typed)
                .font(.system(size: 42, weight: .medium)).foregroundStyle(Color(hex: 0x3C3C43))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 26).padding(.vertical, 18)
                .background(Color(hex: 0xF0F0F4), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            HStack(spacing: 12) {
                Text("↓").font(.system(size: 44, weight: .heavy))
                Text(resultLabel).font(.system(size: 30, weight: .bold))
            }
            .foregroundStyle(good ? Ink.violet : red)
            Text(result)
                .font(.system(size: 44, weight: .semibold))
                .foregroundStyle(good ? .white : Color(hex: 0x3C3C43))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28).padding(.vertical, 20)
                .background(good ? Ink.violet : Color(hex: 0xFFE4E8),
                            in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        }
        .padding(28)
        .frame(width: 820, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
    }

    // MARK: - Slides

    static func hook() -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo("20819356")
            top(y: 360) { SlidesQuiz.box("You know what to say…\njust not in English 😩", size: 66) }
            bossSticker("Can you finish the report today?")
                .rotationEffect(.degrees(-2))
                .position(x: Canvas.safe.midX, y: 1230)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func robot() -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo("7476968", dim: 0.25)
            top(y: 330) { SlidesQuiz.box("Translate apps make you sound like a robot 🤖", size: 60) }
            typedCard(label: "You type", typed: Episode11.languages[0].reply,
                      result: "Okay, me today finishing and telling. 😬", resultLabel: "Word-by-word translation",
                      good: false)
                .rotationEffect(.degrees(1.5))
                .position(x: Canvas.safe.midX, y: 1160)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func language(photo id: String, top text: String, tag: String, name: String,
                         typed: String, english: String) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo(id, dim: 0.25)
            top(y: 340) {
                SlidesQuiz.box(text, size: 60)
                SlidesQuiz.box(tag, size: 48, fill: Ink.violet, ink: .white)
            }
            typedCard(label: "You type in \(name)", typed: typed,
                      result: english, resultLabel: "Key Brain sends", good: true)
                .position(x: Canvas.safe.midX, y: 1160)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func end() -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo("15304367", dim: 0.2)
            top(y: 330) {
                SlidesQuiz.box("Type how you talk.\nSend perfect English ✨", size: 64)
            }
            VStack(spacing: 22) {
                SlidesQuiz.box("Also Roman Urdu, Banglish, Manglish, Arabizi and more 🌏", size: 40)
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
