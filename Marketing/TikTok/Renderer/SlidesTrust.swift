//
//  SlidesTrust.swift
//  Key Brain — two TikTok slideshows from Marketing/Content-Plan-Complaints.md
//
//  charged-en (A1, 5 slides): "My AI keyboard charged me $39.99. I never
//    opened it." → the real Payment reminders screen → 3 free rewrites, Key Brain.
//    Answers complaint #1 (billing traps).
//  mistakes-en (C2, 5 slides): "Spot all 4 mistakes in 5 seconds" quiz →
//    answer → score → the real Fix Grammar result → Key Brain.
//    Answers complaint #5 (wrong corrections).
//
//  Native look, like SlidesQuiz: phone screens behind TikTok-style text boxes,
//  no logo until the last slide. The app screens are real simulator
//  screenshots in Slideshows/app-screens (run from the project folder).
//
//  Use:  render slides charged-en <folder>    render slides mistakes-en <folder>
//

import SwiftUI
import AppKit

enum SlidesTrust {
    static func slides(for id: String) -> [AnyView]? {
        switch id {
        case "charged-en":
            return [AnyView(chargedHook()), AnyView(chargedFamiliar()), AnyView(chargedReminders()),
                    AnyView(chargedYouPick()), AnyView(cta(top: "Try it free first: 3 rewrites, no card 💜"))]
        case "mistakes-en":
            return [AnyView(mistakesHook()), AnyView(mistakesQuestion()), AnyView(mistakesAnswer()),
                    AnyView(mistakesScore()), AnyView(cta(top: "Or fix all 4 in one tap ✨"))]
        default:
            return nil
        }
    }

    /// SlidesQuiz's TikTok-style text box.
    static func box(_ text: String, _ size: CGFloat, _ fill: Color, _ ink: Color) -> some View {
        SlidesQuiz.box(text, size: size, fill: fill, ink: ink)
    }
    private static let red = Color(hex: 0xFE2C55)
    private static let green = Color(hex: 0x22C55E)

    // MARK: - Shared pieces

    /// A real app screenshot in an iPhone-like frame.
    static func screen(_ name: String, width: CGFloat, height: CGFloat? = nil, top: CGFloat = 0) -> some View {
        let path = "Marketing/TikTok/Slideshows/app-screens/\(name).png"
        return Group {
            if let image = NSImage(contentsOfFile: path) {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: width, height: height ?? width * image.size.height / image.size.width,
                           alignment: .top)
                    .offset(y: -top)
                    .frame(width: width, height: height ?? width * image.size.height / image.size.width,
                           alignment: .top)
                    .clipped()
            } else {
                Color.red.frame(width: width, height: height ?? width)   // missing: obvious in preview
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 56, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 56, style: .continuous).stroke(Color.black, lineWidth: 14))
        .shadow(color: .black.opacity(0.35), radius: 30, y: 12)
    }

    /// The last slide: one line, the real Fix Grammar result, and the brand.
    static func cta(top: String) -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: 0x1B1534), Color(hex: 0x3A2A8C)], startPoint: .top, endPoint: .bottom)
            box(top, 54, .white, .black)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 300)
            screen("fix-grammar-result", width: 620)
                .position(x: Canvas.safe.midX, y: 830)
            HStack(spacing: 20) {
                BrandMark(size: 84)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Key Brain").font(.system(size: 46, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                    Text("AI keyboard for iPhone · Coming soon").font(.system(size: 28, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                }
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1330)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    // MARK: - A1: "It charged me and I never opened it"

    /// A dark iPhone lock screen with a card-payment notification.
    static func lockScreen(dim: Double) -> some View {
        ZStack(alignment: .top) {
            LinearGradient(colors: [Color(hex: 0x0F1C3F), Color(hex: 0x3B2A6B), Color(hex: 0x7A3E6E)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                Text("Tuesday 14 January").font(.system(size: 44, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                    .padding(.top, 180)
                Text("7:02").font(.system(size: 230, weight: .bold)).foregroundStyle(.white.opacity(0.92))
                // The notification
                HStack(alignment: .top, spacing: 26) {
                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 44, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 92, height: 92)
                        .background(Color(hex: 0x1E8E5A), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("My Bank").font(.system(size: 38, weight: .bold))
                            Spacer()
                            Text("now").font(.system(size: 32)).opacity(0.6)
                        }
                        Text("Card payment −$39.99").font(.system(size: 38, weight: .semibold))
                        Text("APP SUBSCRIPTION · YEARLY").font(.system(size: 34)).opacity(0.8)
                    }
                    .foregroundStyle(.black)
                }
                .padding(30)
                .background(Color.white.opacity(0.82), in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                .padding(.horizontal, 44)
                .padding(.top, 60)
                Spacer()
            }
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func chargedHook() -> some View {
        ZStack(alignment: .topLeading) {
            lockScreen(dim: 0)
            VStack(spacing: 18) {
                box("My AI keyboard charged me $39.99 😭", 60, .white, .black)
                box("I never even opened it.", 50, .white, .black)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1120)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func chargedFamiliar() -> some View {
        ZStack(alignment: .topLeading) {
            lockScreen(dim: 0.55)
            VStack(spacing: 26) {
                box("“Free trial” 🆓", 56, .white, .black)
                box("→ forgot about it", 52, .white, .black)
                box("→ charged for a whole year 💸", 52, .white, .black)
                Spacer().frame(height: 20)
                box("Sound familiar? 👀", 56, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1090)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func chargedReminders() -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: 0xF4F2FB), Color(hex: 0xE4DEFA)], startPoint: .top, endPoint: .bottom)
            box("So I switched to one that warns you first 🔔", 52, .white, .black)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 290)
            screen("payment-reminders", width: 680, height: 1020, top: 0)
                .position(x: Canvas.safe.midX, y: 960)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func chargedYouPick() -> some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(colors: [Color(hex: 0xF4F2FB), Color(hex: 0xE4DEFA)], startPoint: .top, endPoint: .bottom)
            // The trial and renewal choices, closer up.
            screen("payment-reminders", width: 820, height: 700, top: 600)
                .position(x: Canvas.safe.midX, y: 620)
            VStack(spacing: 18) {
                box("A reminder before the trial ends ✅", 48, .white, .black)
                box("…and before every renewal ✅", 48, .white, .black)
                box("You pick the days. Or turn it off.", 48, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1190)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    // MARK: - C2: "Spot all 4 mistakes"

    static let wrong = "i has went to the meeting yesterday but nobody were their"

    /// A chat with your own message about to be sent (blue bubble = you).
    static func draftChat(dim: Double) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesQuiz.chatScreen(PhoneUI(), bubble: nil, dim: 0)
            VStack(alignment: .trailing, spacing: 24) {
                Text("How was the client meeting? 🙂")
                    .font(.system(size: 50, weight: .medium))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 40).padding(.vertical, 28)
                    .background(Color(hex: 0xE5E5EA), in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(wrong)
                    .font(.system(size: 50, weight: .medium))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 40).padding(.vertical, 28)
                    .background(Color(hex: 0x007AFF), in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                    .frame(maxWidth: 820, alignment: .trailing)
            }
            .padding(.horizontal, 50)
            .padding(.top, 330)
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func mistakesHook() -> some View {
        ZStack(alignment: .topLeading) {
            draftChat(dim: 0)
            box("Spot all 4 mistakes in 5 seconds 👀", 60, .white, .black)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 1000)
            box("Bet you miss one 👉", 54, red, .white)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 1200)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func mistakesQuestion() -> some View {
        ZStack(alignment: .topLeading) {
            draftChat(dim: 0.55)
            VStack(spacing: 34) {
                box("Find all 4 🔍", 62, .white, .black)
                Text(wrong)
                    .font(.system(size: 66, weight: .bold, design: .serif))
                    .foregroundStyle(.black)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(40)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                box("Answer on the next slide 👉", 46, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1000)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    /// "~~i~~ I ~~has went~~ went to the meeting…": each mistake struck out in
    /// red with the fix in green.
    static var markedAnswer: Text {
        func plain(_ s: String) -> Text { Text(s).foregroundStyle(.black) }
        func fix(_ old: String, _ new: String) -> Text {
            Text(old).foregroundStyle(red).strikethrough(true, color: red)
                + Text(" " + new).foregroundStyle(green).fontWeight(.heavy)
        }
        return fix("i", "I") + plain(" ") + fix("has went", "went")
            + plain(" to the meeting yesterday, but nobody ") + fix("were", "was") + plain(" ") + fix("their", "there.")
    }

    static func mistakesAnswer() -> some View {
        ZStack(alignment: .topLeading) {
            draftChat(dim: 0.55)
            VStack(spacing: 34) {
                box("Answer ✅", 62, green, .white)
                markedAnswer
                    .font(.system(size: 62, weight: .bold, design: .serif))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(40)
                    .background(Color.white, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                VStack(alignment: .leading, spacing: 12) {
                    Text("1  i → I (a capital, always)")
                    Text("2  has went → went")
                    Text("3  nobody were → nobody was")
                    Text("4  their → there")
                }
                .font(.system(size: 42, weight: .bold))
                .foregroundStyle(.black)
                .padding(32)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1010)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func mistakesScore() -> some View {
        ZStack(alignment: .topLeading) {
            draftChat(dim: 0.6)
            VStack(spacing: 30) {
                box("How many did you get? 🧠", 64, .white, .black)
                Spacer().frame(height: 20)
                box("4/4  Grammar boss 😎", 50, .white, .black)
                box("2–3  So close 💪", 50, .white, .black)
                box("0–1  Same here 😭", 50, .white, .black)
                Spacer().frame(height: 30)
                box("Comment your score 👇", 54, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 980)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
