//
//  Episode01.swift
//  Key Brain — TikTok series "Translated in My Head", episode 1
//
//  "The 45-minute email": two lines to the boss, seven drafts, and the
//  mistake you only see after Send. No app features; one small sign-off.
//

import SwiftUI

/// Places content inside TikTok's safe area.
struct SafeLayer<Content: View>: View {
    var alignment: Alignment = .leading
    @ViewBuilder var content: Content

    var body: some View {
        content
            .frame(width: Canvas.safe.width, height: Canvas.safe.height, alignment: alignment)
            .position(x: Canvas.safe.midX, y: Canvas.safe.midY)
    }
}

enum Episode01 {
    static let firstDraft = "Dear Sir, I am having a doubt regarding tomorrow's meeting."
    static let finalDraft = "Hi, can we discuss tomorrow's meeting? Kindly revert back."
    static let to = "Manager"
    static let subject = "Tomorrow's meeting"

    /// Scene start times, so the background keeps moving smoothly across cuts.
    static let starts: [Double] = [0, 2.8, 9.0, 13.6, 17.4]

    static var episode: Episode {
        Episode(name: "ep01-the-45-minute-email", scenes: [hook, compose, rewrite, send, message])
    }

    static func plain(_ text: String) -> AttributedString { AttributedString(text) }

    // MARK: 1 — Hook (2.8 s)

    static var hook: Scene {
        Scene(2.8) { t in
            ZStack {
                InkBackground(t: starts[0] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 26) {
                        Pill(text: "POV")
                            .scaleEffect(max(0.001, backOut(progress(t, 0.05, 0.35))), anchor: .leading)
                        PopLine(text: "you need to", t: t, start: 0.3)
                        PopLine(text: "email your boss", t: t, start: 0.55)
                        PopLine(text: "just 2 lines.", t: t, start: 1.0, color: Ink.violetBright)
                    }
                }
                .opacity(exitFade(t, sceneDuration: 2.8))
            }
        }
    }

    // MARK: 2 — First draft and the doubts (6.2 s)

    static var compose: Scene {
        Scene(6.2) { t in
            let enter = easeOut(progress(t, 0, 0.55))
            let body = typed(firstDraft, t, start: 0.7, speed: 17)
            ZStack {
                InkBackground(t: starts[1] + t)
                EmailCard(to: to, subject: subject, message: plain(body), cursorOn: Int(t * 2.5) % 2 == 0)
                    .position(x: Canvas.safe.midX, y: 900)
                    .offset(y: (1 - enter) * 1000)
                ThoughtBubble(text: "“having a doubt”… or “a question”? 🤔", t: t, start: 3.6, tilt: -2)
                    .position(x: 470, y: 255)
                ThoughtBubble(text: "Sir? Ma'am? Just “Hi”?? 😰", t: t, start: 4.2, tilt: 2)
                    .position(x: 520, y: 395)
                ThoughtBubble(text: "Is this too rude??", t: t, start: 4.8, tilt: -3)
                    .position(x: 400, y: 1395)
            }
        }
    }

    // MARK: 3 — Delete, retype, time flies (4.6 s)

    static var rewrite: Scene {
        Scene(4.6) { t in
            let deleting = progress(t, 0, 0.8)
            let body: String = t < 1.6
                ? String(firstDraft.prefix(Int(Double(firstDraft.count) * (1 - deleting))))
                : typed(finalDraft, t, start: 1.9, speed: 26)
            let loop = progress(t, 0, 2.2)
            let draft = 2 + Int(loop * 5.99)
            let minutes = 2 + Int(loop * 45)
            ZStack {
                InkBackground(t: starts[2] + t)
                EmailCard(to: to, subject: subject, message: plain(body), cursorOn: true)
                    .position(x: Canvas.safe.midX, y: 900)
                    .offset(x: shake(t, start: 0, duration: 0.5, amount: 10))
                HStack(spacing: 20) {
                    Text("⏰ 9:\(String(format: "%02d", minutes)) AM")
                        .font(.system(size: 46, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 18)
                        .background(Ink.raised, in: Capsule())
                    Text("Draft #\(draft)")
                        .font(.system(size: 46, weight: .heavy).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 18)
                        .background(Ink.red, in: Capsule())
                        .offset(x: shake(t, start: Double(draft - 2) * 0.37, duration: 0.25, amount: 8))
                }
                .opacity(easeOut(progress(t, 0, 0.3)))
                .position(x: Canvas.safe.midX, y: 340)
                PopLine(text: "…45 minutes later", t: t, start: 2.3, size: 62, color: Ink.muted, weight: .bold)
                    .position(x: Canvas.safe.midX - 130, y: 1390)
            }
        }
    }

    // MARK: 4 — Send… then you read it again (3.8 s)

    static var send: Scene {
        Scene(3.8) { t in
            let fly = easeIn(progress(t, 0.55, 0.45))
            let highlight = progress(t, 2.1, 0.3)
            ZStack {
                InkBackground(t: starts[3] + t)
                EmailCard(to: to, subject: subject, message: plain(finalDraft), sendPressed: progress(t, 0.15, 0.35))
                    .position(x: Canvas.safe.midX, y: 900)
                    .offset(y: -1400 * fly)
                    .scaleEffect(1 - 0.3 * fly)
                    .opacity(1 - fly)
                Text("Sent ✓")
                    .font(.system(size: 64, weight: .heavy))
                    .foregroundStyle(Ink.background)
                    .padding(.horizontal, 48)
                    .padding(.vertical, 22)
                    .background(Ink.green, in: Capsule())
                    .scaleEffect(max(0.001, backOut(progress(t, 0.95, 0.35))))
                    .opacity(1 - progress(t, 1.3, 0.2))
                    .position(x: Canvas.safe.midX, y: 820)
                PopLine(text: "…then you read it again 👀", t: t, start: 1.5, size: 66)
                    .position(x: Canvas.safe.midX, y: 380)
                sentMessage(highlight: highlight)
                    .opacity(easeOut(progress(t, 1.6, 0.3)))
                    .offset(y: (1 - easeOut(progress(t, 1.6, 0.3))) * 30)
                    .offset(x: shake(t, start: 2.1, duration: 0.45, amount: 16))
                    .position(x: Canvas.safe.midX, y: 760)
                ThoughtBubble(text: "“revert” already means reply 💀", t: t, start: 2.6, tilt: -2)
                    .position(x: 470, y: 1080)
            }
        }
    }

    static func sentMessage(highlight: Double) -> some View {
        var text = AttributedString(finalDraft)
        if let range = text.range(of: "revert back") {
            text[range].backgroundColor = Ink.red.opacity(0.9 * highlight)
            if highlight > 0.5 { text[range].foregroundColor = .white }
        }
        return Text(text)
            .font(.system(size: 52, weight: .medium))
            .foregroundStyle(Ink.paperText)
            .lineSpacing(10)
            .padding(44)
            .frame(width: Canvas.safe.width, alignment: .leading)
            .background(Ink.paper, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
    }

    // MARK: 5 — The message (5.1 s)

    static var message: Scene {
        Scene(5.1) { t in
            ZStack {
                InkBackground(t: starts[4] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 18) {
                        PopLine(text: "You're not bad", t: t, start: 0.15, size: 88)
                        PopLine(text: "at English.", t: t, start: 0.35, size: 88)
                        Spacer().frame(height: 44)
                        PopLine(text: "You're translating", t: t, start: 1.25, size: 72, color: Ink.muted, weight: .bold)
                        PopLine(text: "in your head —", t: t, start: 1.55, size: 72, color: Ink.muted, weight: .bold)
                        PopLine(text: "at full speed.", t: t, start: 1.85, size: 72, color: Ink.violetBright, weight: .heavy)
                        Spacer().frame(height: 56)
                        Pill(text: "Same? Part 2 → follow")
                            .scaleEffect(max(0.001, backOut(progress(t, 2.9, 0.35))), anchor: .leading)
                        Spacer()
                        SignOff(t: t, start: 3.5)
                    }
                    .padding(.vertical, 40)
                }
            }
        }
    }
}
