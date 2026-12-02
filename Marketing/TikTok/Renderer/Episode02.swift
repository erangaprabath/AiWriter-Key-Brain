//
//  Episode02.swift
//  Key Brain — TikTok series "Translated in My Head", episode 2
//
//  "Just type in Singlish": struggling to write it in English? Type it the
//  way you think — in Singlish — tap ✦ To English, and send perfect English
//  in seconds.
//
//  Sinhala used (everyday, in English letters):
//    mama heta office enna bæ = I can't come to the office tomorrow
//    meeting eka online karamu = let's do the meeting online
//    mata poddak late wenawa = I'm running a little late
//    kæwada? = have you eaten?
//    eka hari, mama karannam = that's fine, I'll do it
//

import SwiftUI

enum Episode02 {
    static let singlish = "mama heta office enna bæ, meeting eka online karamu"
    static let english = "I can't come to the office tomorrow. Can we do the meeting online?"
    static let oldAttempts = ["I cannot able to come", "I am not coming tomorrow??"]
    static let examples: [(String, String)] = [
        ("mata poddak late wenawa", "I'm running a little late."),
        ("kæwada?", "Have you eaten?"),
        ("eka hari, mama karannam", "That's fine, I'll do it.")
    ]

    static let durations: [Double] = [2.8, 3.0, 5.2, 3.6, 2.8, 4.4, 4.6]
    static var starts: [Double] {
        durations.indices.map { index in durations.prefix(index).reduce(0, +) }
    }

    static var episode: Episode {
        Episode(name: "ep02-type-in-singlish",
                scenes: [hook, oldWay, typeSinglish, convert, send, examplesScene, end])
    }

    /// The phone, scaled up and centred in the safe area, below the label line.
    static let phoneScale: CGFloat = 1.5
    static let phoneCenter = CGPoint(x: Canvas.safe.midX, y: 852)
    static let labelY: CGFloat = 238

    static func phone(_ state: PhoneState, enter: Double = 1) -> some View {
        PhoneMock(state: state)
            .scaleEffect(phoneScale)
            .position(phoneCenter)
            .offset(y: (1 - enter) * 1300)
    }

    static func label(_ text: String, t: Double, start: Double, end: Double? = nil, color: Color = Ink.text) -> some View {
        let out = end.map { 1 - progress(t, $0, 0.2) } ?? 1
        return PopLine(text: text, t: t, start: start, size: 60, color: color)
            .opacity(out)
            .frame(width: Canvas.safe.width, alignment: .center)
            .position(x: Canvas.safe.midX, y: labelY)
    }

    // MARK: 1 — Hook (2.8 s)

    static var hook: Scene {
        Scene(2.8) { t in
            ZStack {
                InkBackground(t: starts[0] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 24) {
                        Pill(text: "Singlish edition 🇱🇰")
                            .scaleEffect(max(0.001, backOut(progress(t, 0.05, 0.35))), anchor: .leading)
                        PopLine(text: "Struggle with", t: t, start: 0.3)
                        PopLine(text: "English? 😩", t: t, start: 0.5)
                        Spacer().frame(height: 24)
                        PopLine(text: "Just type in", t: t, start: 1.1, color: Ink.muted)
                        PopLine(text: "Singlish.", t: t, start: 1.3, size: 120, color: Ink.violetBright)
                    }
                }
                .opacity(exitFade(t, sceneDuration: 2.8))
            }
        }
    }

    // MARK: 2 — The old way (3.0 s)

    static var oldWay: Scene {
        Scene(3.0) { t in
            ZStack {
                InkBackground(t: starts[1] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 30) {
                        SectionLabel(text: "THE OLD WAY 🥲", color: Ink.pink)
                            .opacity(easeOut(progress(t, 0, 0.25)))
                        VStack(alignment: .leading, spacing: 30) {
                            attempt(oldAttempts[0], t: t, start: 0.3)
                            attempt(oldAttempts[1], t: t, start: 1.25)
                        }
                        .padding(44)
                        .frame(width: Canvas.safe.width, alignment: .leading)
                        .background(Ink.raised, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                        Text("⏰ 21 minutes later…")
                            .font(.system(size: 50, weight: .heavy))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 34)
                            .padding(.vertical, 20)
                            .background(Ink.red, in: Capsule())
                            .scaleEffect(max(0.001, backOut(progress(t, 2.25, 0.35))), anchor: .leading)
                    }
                }
                .opacity(exitFade(t, sceneDuration: 3.0))
            }
        }
    }

    static func attempt(_ text: String, t: Double, start: Double) -> some View {
        let speed = 30.0
        let crossAt = start + Double(text.count) / speed + 0.12
        let crossed = t >= crossAt
        return Text(typed(text, t, start: start, speed: speed) + (t >= start && !crossed ? "|" : ""))
            .font(.system(size: 52, weight: .semibold))
            .foregroundStyle(crossed ? Ink.muted : Ink.text)
            .strikethrough(crossed, color: Ink.red)
            .overlay(alignment: .trailing) {
                if crossed {
                    Text("❌").font(.system(size: 44)).offset(x: 66)
                        .scaleEffect(max(0.001, backOut(progress(t, crossAt, 0.3))))
                }
            }
            .offset(x: shake(t, start: crossAt, duration: 0.35, amount: 12))
            .opacity(t >= start ? 1 : 0)
    }

    // MARK: 3 — Type the way you think (5.2 s)

    static var typeSinglish: Scene {
        Scene(5.2) { t in
            let typedText = typed(singlish, t, start: 0.7, speed: 16)
            let current = typedText.last.map { String($0).lowercased() }
            let typing = typedText.count < singlish.count && t >= 0.7
            ZStack {
                InkBackground(t: starts[2] + t)
                phone(PhoneState(fieldText: typedText,
                                 pressedKey: typing ? current : nil),
                      enter: easeOut(progress(t, 0, 0.5)))
                label("Type the way you think 👇", t: t, start: 0.3)
            }
        }
    }

    // MARK: 4 — Tap ✦ To English (3.6 s)

    static var convert: Scene {
        Scene(3.6) { t in
            let converted = t >= 1.05
            ZStack {
                InkBackground(t: starts[3] + t)
                phone(PhoneState(fieldText: converted ? english : singlish,
                                 fieldIsEnglish: converted,
                                 stripConverted: converted,
                                 toEnglishTap: progress(t, 0.4, 0.55),
                                 sparkle: progress(t, 1.05, 0.9)))
                label("Tap ✦ To English", t: t, start: 0, end: 1.0)
                label("Singlish → English ✨", t: t, start: 1.15, color: Ink.violetBright)
            }
        }
    }

    // MARK: 5 — Send (2.8 s)

    static var send: Scene {
        Scene(2.8) { t in
            let sent = t >= 0.55
            ZStack {
                InkBackground(t: starts[4] + t)
                phone(PhoneState(fieldText: sent ? "" : english,
                                 fieldIsEnglish: !sent,
                                 sentText: sent ? english : nil,
                                 sentProgress: progress(t, 0.55, 0.35),
                                 sendTap: progress(t, 0.2, 0.4)))
                Text("Sent in 5 seconds ⚡")
                    .font(.system(size: 56, weight: .heavy))
                    .foregroundStyle(Ink.background)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 20)
                    .background(Ink.green, in: Capsule())
                    .scaleEffect(max(0.001, backOut(progress(t, 0.95, 0.35))))
                    .position(x: Canvas.safe.midX, y: labelY)
            }
            .opacity(exitFade(t, sceneDuration: 2.8))
        }
    }

    // MARK: 6 — More examples (4.4 s)

    static var examplesScene: Scene {
        Scene(4.4) { t in
            ZStack {
                InkBackground(t: starts[5] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 30) {
                        PopLine(text: "Works for anything:", t: t, start: 0, size: 68)
                        ForEach(examples.indices, id: \.self) { index in
                            exampleCard(examples[index], t: t, start: 0.45 + Double(index) * 1.0)
                        }
                    }
                }
                .opacity(exitFade(t, sceneDuration: 4.4))
            }
        }
    }

    static func exampleCard(_ pair: (String, String), t: Double, start: Double) -> some View {
        let p = progress(t, start, 0.35)
        let flip = progress(t, start + 0.45, 0.3)
        return VStack(alignment: .leading, spacing: 14) {
            Text(pair.0)
                .font(.system(size: 44, weight: .medium).italic())
                .foregroundStyle(Ink.paperMuted)
            HStack(spacing: 14) {
                Image(systemName: "arrow.down")
                    .font(.system(size: 34, weight: .heavy))
                    .foregroundStyle(Ink.violet)
                Text(pair.1)
                    .font(.system(size: 50, weight: .heavy))
                    .foregroundStyle(Ink.paperText)
            }
            .opacity(easeOut(flip))
            .offset(y: (1 - easeOut(flip)) * 14)
        }
        .padding(38)
        .frame(width: Canvas.safe.width, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
        .scaleEffect(max(0.001, 0.9 + 0.1 * backOut(p)), anchor: .leading)
        .opacity(easeOut(p))
    }

    // MARK: 7 — End (4.6 s)

    static var end: Scene {
        Scene(4.6) { t in
            let brand = progress(t, 1.9, 0.5)
            ZStack {
                InkBackground(t: starts[6] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 18) {
                        PopLine(text: "Type in Singlish.", t: t, start: 0.15, size: 84)
                        PopLine(text: "Send it in", t: t, start: 0.6, size: 84, color: Ink.muted)
                        PopLine(text: "perfect English.", t: t, start: 0.85, size: 84, color: Ink.violetBright)
                        Spacer().frame(height: 90)
                        HStack(spacing: 24) {
                            BrandMark(size: 110)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Key Brain")
                                    .font(.system(size: 64, weight: .heavy))
                                    .fontWidth(.expanded)
                                    .foregroundStyle(Ink.text)
                                Text("AI keyboard for iPhone")
                                    .font(.system(size: 38, weight: .semibold))
                                    .foregroundStyle(Ink.muted)
                            }
                        }
                        .opacity(easeOut(brand))
                        .scaleEffect(0.9 + 0.1 * backOut(brand), anchor: .leading)
                    }
                }
            }
        }
    }
}
