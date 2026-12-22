//
//  Components.swift
//  Key Brain — TikTok renderer
//
//  Reusable pieces for the series, in the app's Ink & Violet colours.
//

import SwiftUI
import AppKit

/// One of the app's tool icons (Phosphor duotone SVGs in the app's asset
/// catalog), read straight from the project folder and drawn in the tool's
/// color (the light shades: the chips and buttons behind them are white).
struct AssetIcon: View {
    let name: String
    var size: CGFloat = 16
    var color: Color? = nil

    private static let tints: [String: UInt] = [
        "tool.transliterate": 0x6D4AFF, "quick.reply": 0x0891B2, "tool.simplify": 0x65A30D,
        "tool.translate": 0x4F46E5, "tool.friendly": 0xE11D48,
    ]

    var body: some View {
        if let image = NSImage(contentsOfFile: "KeyboardUI/ToolIcons.xcassets/\(name).imageset/\(name).svg") {
            Image(nsImage: image).renderingMode(.template).resizable().interpolation(.high)
                .foregroundStyle(color ?? Color(hex: Self.tints[name] ?? 0xFFFFFF))
                .frame(width: size, height: size)
        } else {
            Color.clear.frame(width: size, height: size)
        }
    }
}

/// The app's Reply-button colour: ink to indigo.
let replyFill = LinearGradient(colors: [Color(hex: 0x17122B), Color(hex: 0x3A2A8C)],
                               startPoint: .leading, endPoint: .trailing)

// MARK: - Colours

enum Ink {
    static let background = Color(hex: 0x0E0B1A)
    static let raised = Color(hex: 0x1D1930)
    static let violet = Color(hex: 0x6D4AFF)
    static let violetBright = Color(hex: 0x9B82FF)
    static let pink = Color(hex: 0xE070B8)
    static let text = Color.white
    static let muted = Color(hex: 0xB9B3CC)
    static let red = Color(hex: 0xFF5A6E)
    static let green = Color(hex: 0x4ADE80)
    static let paper = Color(hex: 0xF6F5FA)
    static let paperText = Color(hex: 0x0E0B1A)
    static let paperMuted = Color(hex: 0x5C586E)
}

// MARK: - Background

/// Ink background with two slow violet glows, so no frame is ever still.
struct InkBackground: View {
    let t: Double

    var body: some View {
        ZStack {
            Ink.background
            Circle()
                .fill(Ink.violet.opacity(0.45))
                .frame(width: 900, height: 900)
                .blur(radius: 220)
                .offset(x: -260 + sin(t * 0.6) * 90, y: -620 + cos(t * 0.5) * 70)
            Circle()
                .fill(Ink.pink.opacity(0.22))
                .frame(width: 800, height: 800)
                .blur(radius: 240)
                .offset(x: 300 + cos(t * 0.45) * 80, y: 520 + sin(t * 0.55) * 90)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}

// MARK: - Text

/// A label chip, e.g. "POV".
struct Pill: View {
    let text: String
    var color: Color = Ink.violet

    var body: some View {
        Text(text)
            .font(.system(size: 40, weight: .heavy))
            .foregroundStyle(.white)
            .padding(.horizontal, 30)
            .padding(.vertical, 14)
            .background(color, in: Capsule())
    }
}

/// A headline line that pops in at `start`.
struct PopLine: View {
    let text: String
    let t: Double
    let start: Double
    var size: CGFloat = 96
    var color: Color = Ink.text
    var weight: Font.Weight = .heavy

    var body: some View {
        let p = progress(t, start, 0.35)
        Text(text)
            .font(.system(size: size, weight: weight))
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .opacity(easeOut(p))
            .offset(y: (1 - easeOut(p)) * 40)
            .scaleEffect(0.92 + 0.08 * backOut(p), anchor: .leading)
    }
}

// MARK: - Email card

struct EmailCard: View {
    let to: String
    let subject: String
    let message: AttributedString
    /// Show a blinking cursor after the body.
    var cursorOn: Bool = false
    var sendPressed: Double = 0

    var bodyText: some View {
        var text = message
        if cursorOn {
            var cursor = AttributedString("|")
            cursor.foregroundColor = Ink.violet
            text += cursor
        }
        return Text(text)
            .font(.system(size: 50, weight: .medium))
            .foregroundStyle(Ink.paperText)
            .lineSpacing(10)
            .frame(maxWidth: .infinity, minHeight: 330, alignment: .topLeading)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("New message")
                    .font(.system(size: 38, weight: .bold))
                    .foregroundStyle(Ink.paperText)
                Spacer()
                Text("Send")
                    .font(.system(size: 36, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 34)
                    .padding(.vertical, 16)
                    .background(Ink.violet, in: Capsule())
                    .scaleEffect(1 - 0.12 * sin(sendPressed * .pi))
            }
            .padding(.bottom, 28)
            row("To:", to)
            row("Subject:", subject)
            bodyText
                .padding(.top, 30)
        }
        .padding(44)
        .frame(width: Canvas.safe.width)
        .background(Ink.paper, in: RoundedRectangle(cornerRadius: 48, style: .continuous))
        .shadow(color: .black.opacity(0.45), radius: 40, y: 20)
    }

    private func row(_ label: String, _ value: String) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                Text(label).foregroundStyle(Ink.paperMuted)
                Text(value).foregroundStyle(Ink.paperText)
                Spacer()
            }
            .font(.system(size: 38, weight: .medium))
            .padding(.vertical, 16)
            Rectangle().fill(Color(hex: 0xE2DEEC)).frame(height: 2)
        }
    }
}

// MARK: - Thought bubble

struct ThoughtBubble: View {
    let text: String
    let t: Double
    let start: Double
    var tilt: Double = 0

    var body: some View {
        let p = progress(t, start, 0.4)
        Text(text)
            .font(.system(size: 44, weight: .bold))
            .foregroundStyle(Ink.paperText)
            .padding(.horizontal, 34)
            .padding(.vertical, 24)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 40, style: .continuous))
            .overlay(alignment: .bottomLeading) {
                Circle().fill(.white).frame(width: 30, height: 30).offset(x: 40, y: 22)
            }
            .shadow(color: .black.opacity(0.35), radius: 20, y: 10)
            .rotationEffect(.degrees(tilt))
            .scaleEffect(max(0.001, backOut(p)))
            .opacity(p > 0 ? 1 : 0)
    }
}

// MARK: - End card

/// Last scene of every episode: the message, then the small sign-off.
struct SignOff: View {
    let t: Double
    let start: Double

    var body: some View {
        let p = progress(t, start, 0.5)
        HStack(spacing: 18) {
            BrandMark(size: 64)
            Text("Key Brain")
                .font(.system(size: 40, weight: .heavy))
                .fontWidth(.expanded)
                .foregroundStyle(Ink.text)
        }
        .opacity(easeOut(p))
        .offset(y: (1 - easeOut(p)) * 20)
    }
}

// MARK: - Chat screen

/// Top of a chat: avatar, name and a subtitle.
struct ChatHeader: View {
    let name: String
    let subtitle: String
    var avatar: String = "M"
    var avatarColor: Color = Ink.violet

    var body: some View {
        HStack(spacing: 22) {
            Text(avatar)
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 92, height: 92)
                .background(avatarColor, in: Circle())
            VStack(alignment: .leading, spacing: 4) {
                Text(name).font(.system(size: 46, weight: .heavy)).foregroundStyle(Ink.text)
                Text(subtitle).font(.system(size: 32, weight: .medium)).foregroundStyle(Ink.muted)
            }
            Spacer()
        }
        .frame(width: Canvas.safe.width)
    }
}

/// A chat message that pops in at `start`. Outgoing = violet, on the right.
struct ChatBubble: View {
    let text: String
    let outgoing: Bool
    var time: String? = nil
    let t: Double
    let start: Double

    var body: some View {
        let p = progress(t, start, 0.35)
        HStack {
            if outgoing { Spacer(minLength: 120) }
            VStack(alignment: .trailing, spacing: 8) {
                Text(text)
                    .font(.system(size: 50, weight: .medium))
                    .foregroundStyle(outgoing ? .white : Ink.paperText)
                    .lineSpacing(6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let time {
                    Text(time)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(outgoing ? Color.white.opacity(0.75) : Ink.paperMuted)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 36)
            .padding(.vertical, 26)
            .background(outgoing ? Ink.violet : Color.white,
                        in: RoundedRectangle(cornerRadius: 42, style: .continuous))
            .frame(maxWidth: 700, alignment: outgoing ? .trailing : .leading)
            if !outgoing { Spacer(minLength: 120) }
        }
        .frame(width: Canvas.safe.width)
        .scaleEffect(max(0.001, 0.85 + 0.15 * backOut(p)), anchor: outgoing ? .bottomTrailing : .bottomLeading)
        .opacity(easeOut(p))
    }
}

/// A small section label, e.g. "🧠 MY BRAIN".
struct SectionLabel: View {
    let text: String
    var color: Color = Ink.violetBright

    var body: some View {
        Text(text)
            .font(.system(size: 36, weight: .heavy))
            .kerning(2)
            .foregroundStyle(color)
    }
}

// MARK: - Phone with the Key Brain keyboard

/// The phone's own words (chat app and keyboard), in the video's language.
/// Keyboard labels are the app's real translations (Core/Localizable.xcstrings).
struct PhoneUI {
    var manager = "Manager"
    var online = "online"
    var copied = "Copied"
    var message = "Message"
    var inSimpleWords = "In simple words"
    var toEnglish = "To English"
    /// "%@ applied" in the app.
    var applied = "To English applied"
    var undo = "Undo"
    var reply = "Reply"
    var simplify = "Simplify"
    var translate = "Translate"
    var friendly = "Friendly"
    var space = "space"
    var returnKey = "return"

    static let english = PhoneUI()
}

/// Everything that changes on the phone over time.
struct PhoneState {
    var ui: PhoneUI = .english
    var fieldText: String = ""
    /// Field text is the English result (darker, bolder) rather than Singlish.
    var fieldIsEnglish = false
    var sentText: String? = nil
    var sentProgress: Double = 0
    /// The strip shows "Converted to English · Undo" instead of the tools.
    var stripConverted = false
    /// 0…1 while a finger taps "To English" (0 = no tap).
    var toEnglishTap: Double = 0
    /// 0…1 while a finger taps the send button.
    var sendTap: Double = 0
    /// The letter key being pressed, lowercase.
    var pressedKey: String? = nil
    /// 0…1 sparkle burst on the field after converting.
    var sparkle: Double = 0
    /// The message from the manager.
    var incoming: String = "Are you coming to the office tomorrow?"
    /// "Copied" shows under the incoming message.
    var incomingCopied = false
    /// The strip offers Reply · Simplify · Translate (something was copied).
    var stripOffer = false
    /// 0…1 while a finger taps Simplify.
    var simplifyTap: Double = 0
    /// The copied message in simple words, shown above the field.
    var simplified: String? = nil
    var simplifiedProgress: Double = 0
}

/// An iPhone showing a chat with the manager and the Key Brain keyboard.
/// Drawn at iPhone size (370×780 pt screen); scale it up where it's used.
struct PhoneMock: View {
    let state: PhoneState

    static let screenWidth: CGFloat = 370
    static let screenHeight: CGFloat = 712

    var body: some View {
        VStack(spacing: 0) {
            Capsule().fill(Color.black).frame(width: 100, height: 28).padding(.top, 10).padding(.bottom, 6)
            header
            Rectangle().fill(Color(hex: 0xE2DEEC)).frame(height: 1)
            VStack(spacing: 10) {
                Spacer(minLength: 0)
                chatBubble(state.incoming, outgoing: false, time: "11:38 PM")
                if state.incomingCopied {
                    HStack {
                        Label(state.ui.copied, systemImage: "doc.on.doc.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9).padding(.vertical, 5)
                            .background(Ink.violet, in: Capsule())
                        Spacer()
                    }
                }
                if let sent = state.sentText {
                    chatBubble(sent, outgoing: true, time: "11:39 PM ✓✓")
                        .scaleEffect(max(0.001, 0.85 + 0.15 * backOut(state.sentProgress)), anchor: .bottomTrailing)
                        .opacity(easeOut(state.sentProgress))
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            if let simplified = state.simplified {
                simplifiedCard(simplified)
                    .scaleEffect(max(0.001, 0.9 + 0.1 * backOut(state.simplifiedProgress)), anchor: .bottom)
                    .opacity(easeOut(state.simplifiedProgress))
            }
            field
            KeyboardMock(state: state)
        }
        .frame(width: Self.screenWidth, height: Self.screenHeight)
        .background(Ink.paper)
        .clipShape(RoundedRectangle(cornerRadius: 46, style: .continuous))
        .padding(10)
        .background(Color.black, in: RoundedRectangle(cornerRadius: 56, style: .continuous))
        // Glow drawn behind the phone (a .shadow would tint everything on the screen).
        .background(
            RoundedRectangle(cornerRadius: 56, style: .continuous)
                .fill(Ink.violet.opacity(0.6))
                .blur(radius: 50)
                .offset(y: 24)
        )
    }

    private var header: some View {
        HStack(spacing: 10) {
            Text(String(state.ui.manager.prefix(1)).uppercased())
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(Ink.violet, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(state.ui.manager).font(.system(size: 16, weight: .bold)).foregroundStyle(Ink.paperText)
                Text(state.ui.online).font(.system(size: 12, weight: .medium)).foregroundStyle(Ink.paperMuted)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    /// The keyboard's Simplify result: "In simple words" and the message.
    private func simplifiedCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                AssetIcon(name: "tool.simplify", size: 16)
                Text(state.ui.inSimpleWords).font(.system(size: 13, weight: .bold)).foregroundStyle(Ink.paperText)
            }
            Text(text)
                .font(.system(size: 17, weight: .semibold))
                .foregroundStyle(Ink.paperText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(Color(hex: 0xD5D6DB), lineWidth: 1))
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func chatBubble(_ text: String, outgoing: Bool, time: String) -> some View {
        HStack {
            if outgoing { Spacer(minLength: 40) }
            VStack(alignment: .trailing, spacing: 3) {
                Text(text)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(outgoing ? .white : Ink.paperText)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(time)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(outgoing ? Color.white.opacity(0.75) : Ink.paperMuted)
            }
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(outgoing ? Ink.violet : Color(hex: 0xE9E6F1), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .frame(maxWidth: 290, alignment: outgoing ? .trailing : .leading)
            if !outgoing { Spacer(minLength: 40) }
        }
    }

    private var field: some View {
        HStack(alignment: .bottom, spacing: 8) {
            Group {
                if state.fieldText.isEmpty {
                    Text(state.ui.message).foregroundStyle(Color(hex: 0xA8A3B8))
                } else {
                    Text(state.fieldText + (state.fieldIsEnglish ? "" : "|"))
                        .foregroundStyle(state.fieldIsEnglish ? Ink.paperText : Color(hex: 0x3C3850))
                }
            }
            .font(.system(size: 22, weight: state.fieldIsEnglish ? .semibold : .medium))
            .lineSpacing(2)
            .frame(maxWidth: .infinity, minHeight: 70, alignment: .topLeading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(state.fieldIsEnglish ? Ink.violet : Color(hex: 0xE2DEEC), lineWidth: state.fieldIsEnglish ? 2 : 1)
            )
            .overlay(alignment: .topTrailing) {
                if state.sparkle > 0 && state.sparkle < 1 {
                    Text("✨")
                        .font(.system(size: 30))
                        .scaleEffect(backOut(min(1, state.sparkle * 2)))
                        .opacity(1 - easeIn(state.sparkle))
                        .offset(x: 8, y: -18)
                }
            }
            Image(systemName: "arrow.up")
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 38, height: 38)
                .background(state.fieldText.isEmpty ? Color(hex: 0xC9C4D8) : Ink.violet, in: Circle())
                .scaleEffect(1 - 0.18 * sin(state.sendTap * .pi))
                .overlay { TapRing(progress: state.sendTap) }
        }
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }
}

/// A finger tap: a ring that grows and fades.
struct TapRing: View {
    let progress: Double

    var body: some View {
        if progress > 0 && progress < 1 {
            Circle()
                .fill(Color.white.opacity(0.55 * (1 - progress)))
                .overlay(Circle().stroke(Ink.violet.opacity(0.8 * (1 - progress)), lineWidth: 3))
                .frame(width: 54, height: 54)
                .scaleEffect(0.6 + 0.8 * easeOut(progress))
        }
    }
}

/// The Key Brain keyboard (Typing + AI), as the app looks now: Apple-style
/// keys, the quick strip with the tool icons, and the ✦ tab.
struct KeyboardMock: View {
    let state: PhoneState

    private let unit: CGFloat = 31.6
    private let gap: CGFloat = 5
    private let base = Color(hex: 0xE2E3E8)

    var body: some View {
        VStack(spacing: 9) {
            strip
            row(Array("qwertyuiop").map(String.init))
            row(Array("asdfghjkl").map(String.init))
            HStack(spacing: gap) {
                key(symbol: "shift", width: unit * 1.35)
                ForEach(Array("zxcvbnm").map(String.init), id: \.self) { key(letter: $0) }
                key(symbol: "delete.left", width: unit * 1.35)
            }
            HStack(spacing: gap) {
                key(label: "123", width: unit * 1.25)
                key(symbol: "face.smiling", width: unit * 1.25)
                key(label: state.ui.space, width: unit * 5.1, muted: true)
                key(label: state.ui.returnKey, width: unit * 2.3)
            }
            Capsule().fill(Ink.paperText.opacity(0.85)).frame(width: 120, height: 5).padding(.top, 8)
        }
        .padding(.top, 6)
        .padding(.bottom, 8)
        .frame(width: PhoneMock.screenWidth)
        .background(base)
    }

    private var strip: some View {
        HStack(spacing: 5) {
            if state.stripConverted {
                Label(state.ui.applied, systemImage: "checkmark.circle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Color(hex: 0x15803D))
                Spacer(minLength: 4)
                Label(state.ui.undo, systemImage: "arrow.uturn.backward")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Ink.violet, in: Capsule())
            } else if state.stripOffer {
                offerButton(state.ui.reply, icon: "quick.reply")
                offerButton(state.ui.simplify, icon: "tool.simplify")
                    .scaleEffect(1 - 0.12 * sin(state.simplifyTap * .pi))
                    .overlay { TapRing(progress: state.simplifyTap) }
                offerButton(state.ui.translate, icon: "tool.translate")
            } else {
                chip(state.ui.toEnglish, icon: "tool.transliterate")
                    .scaleEffect(1 - 0.12 * sin(state.toEnglishTap * .pi))
                    .overlay { TapRing(progress: state.toEnglishTap) }
                chip(state.ui.reply, icon: "quick.reply")
                chip(state.ui.friendly, icon: "tool.friendly")
                Spacer(minLength: 0)
            }
            Image(systemName: "sparkles")
                .font(.system(size: 15, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 40, height: 32)
                .background(Ink.violet, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        }
        .padding(.horizontal, 6)
        .frame(height: 36)
    }

    private func chip(_ title: String, icon: String) -> some View {
        HStack(spacing: 4) {
            AssetIcon(name: icon, size: 15)
            Text(title).font(.system(size: 12, weight: .bold)).lineLimit(1).minimumScaleFactor(0.75)
        }
        .foregroundStyle(Ink.paperText)
        .padding(.horizontal, 9)
        .frame(height: 30)
        .background(Color.white, in: Capsule())
    }

    /// One of Reply · Simplify · Translate: the icon on a white disc, on the app's gradient.
    private func offerButton(_ title: String, icon: String) -> some View {
        HStack(spacing: 4) {
            AssetIcon(name: icon, size: 12)
                .frame(width: 18, height: 18)
                .background(Color.white, in: Circle())
            Text(title).font(.system(size: 11.5, weight: .bold)).lineLimit(1).minimumScaleFactor(0.8)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 7)
        .frame(maxWidth: .infinity)
        .frame(height: 30)
        .background(replyFill, in: Capsule())
    }

    private func row(_ letters: [String]) -> some View {
        HStack(spacing: gap) {
            ForEach(letters, id: \.self) { key(letter: $0) }
        }
    }

    private func key(letter: String) -> some View {
        let pressed = state.pressedKey == letter
        return Text(letter)
            .font(.system(size: 19, weight: .regular))
            .foregroundStyle(Color.black)
            .frame(width: unit, height: 40)
            .background(pressed ? Color(hex: 0xD1D3D9) : Color.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            .scaleEffect(pressed ? 1.12 : 1, anchor: .bottom)
    }

    private func key(label: String = "", symbol: String? = nil, width: CGFloat, muted: Bool = false) -> some View {
        Group {
            if let symbol { Image(systemName: symbol).font(.system(size: 15, weight: .medium)) }
            else { Text(label).font(.system(size: 14, weight: .regular)) }
        }
        .foregroundStyle(muted ? Color(hex: 0x6E6E73) : Color.black)
        .frame(width: width, height: 40)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}
