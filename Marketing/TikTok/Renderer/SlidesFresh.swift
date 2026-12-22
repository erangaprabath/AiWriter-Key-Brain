//
//  SlidesFresh.swift
//  Key Brain — fresh-start TikTok slideshows from growth/hooks.md (21 Dec 2026)
//
//  hook-01 (3 slides, complaint C1 billing traps):
//    "free trial. forgot. $39.99 gone." → "what if it told you the day before?"
//    → the real Payment reminders screen, Key Brain.
//  hook-06 (3 slides, complaint C4 Full Access):
//    "why does my keyboard need to read everything I type??" → the in-app
//    Fix Grammar result (no keyboard, no Full Access) → "AI in the keyboard is
//    your choice", Key Brain.
//
//  Texted-to-a-friend tone, lowercase. No app name or logo before the last slide.
//  Calm drawn backgrounds, no photos of people. App screens are real simulator
//  screenshots in Slideshows/app-screens (run from the project folder).
//
//  Use:  render slides hook-01 <folder>    render slides hook-06 <folder>
//

import SwiftUI
import AppKit

enum SlidesFresh {
    static func slides(for id: String) -> [AnyView]? {
        switch id {
        case "hook-01": return [AnyView(trialHook()), AnyView(trialWhatIf()), AnyView(trialReminders())]
        case "hook-06": return [AnyView(accessHook()), AnyView(accessDontGive()), AnyView(accessChoice())]
        case "hook-11": return [AnyView(keyHook()), AnyView(keyFreeAI()), AnyView(keyPrice())]
        case "hook-13": return [AnyView(subsHook()), AnyView(subsWhatIf()), AnyView(subsPrice())]
        default: return nil
        }
    }

    private static func box(_ text: String, _ size: CGFloat, _ fill: Color = .white, _ ink: Color = .black) -> some View {
        SlidesQuiz.box(text, size: size, fill: fill, ink: ink)
    }
    private static let red = Color(hex: 0xFE2C55)
    private static let lilac = LinearGradient(colors: [Color(hex: 0xF4F2FB), Color(hex: 0xE4DEFA)],
                                              startPoint: .top, endPoint: .bottom)

    /// Small brand line for the last slide only.
    private static func brand(y: CGFloat, dark: Bool) -> some View {
        HStack(spacing: 20) {
            BrandMark(size: 80)
            VStack(alignment: .leading, spacing: 2) {
                Text("Key Brain").font(.system(size: 44, weight: .heavy)).fontWidth(.expanded)
                Text("AI keyboard for iPhone · Coming soon").font(.system(size: 28, weight: .semibold)).opacity(0.75)
            }
            .foregroundStyle(dark ? Color.white : Color.black)
        }
        .frame(width: Canvas.safe.width)
        .position(x: Canvas.safe.midX, y: y)
    }

    private static func page<V: View>(@ViewBuilder _ content: () -> V) -> some View {
        ZStack(alignment: .topLeading) { content() }
            .frame(width: Canvas.width, height: Canvas.height)
    }

    // MARK: - Hook 1: "free trial. forgot. $39.99 gone."

    static func trialHook() -> some View {
        page {
            SlidesTrust.lockScreen(dim: 0)
            VStack(spacing: 18) {
                box("free trial.", 66)
                box("forgot.", 66)
                box("$39.99 gone. 🫠", 66, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1130)
        }
    }

    static func trialWhatIf() -> some View {
        page {
            SlidesTrust.lockScreen(dim: 0.6)
            VStack(spacing: 22) {
                box("every app: “cancel anytime” 🙂", 52)
                box("also every app: never reminds you", 52)
                Spacer().frame(height: 24)
                box("what if it just… told you the day before? 🔔", 58, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1060)
        }
    }

    static func trialReminders() -> some View {
        page {
            lilac
            box("found one that does. you even pick the days", 50)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 270)
            SlidesTrust.screen("payment-reminders", width: 680, height: 1000, top: 0)
                .position(x: Canvas.safe.midX, y: 900)
            brand(y: 1500, dark: false)
        }
    }

    // MARK: - Hook 6: "why does my keyboard need to read everything?"

    /// A drawn, calm "Allow Full Access?" prompt (not Apple's exact wording).
    static func accessPrompt(dim: Double) -> some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x1B2A4A), Color(hex: 0x2F3E6E), Color(hex: 0x51507F)],
                           startPoint: .top, endPoint: .bottom)
            VStack(spacing: 0) {
                VStack(spacing: 18) {
                    Text("Allow Full Access?").font(.system(size: 48, weight: .bold))
                    Text("This keyboard could send anything you type, including messages and card numbers.")
                        .font(.system(size: 34))
                        .multilineTextAlignment(.center)
                        .opacity(0.8)
                }
                .padding(.horizontal, 44).padding(.vertical, 42)
                Divider()
                HStack(spacing: 0) {
                    Text("Don't Allow").frame(maxWidth: .infinity)
                    Divider().frame(height: 96)
                    Text("Allow").fontWeight(.semibold).frame(maxWidth: .infinity)
                }
                .font(.system(size: 40))
                .foregroundStyle(Color(hex: 0x0A84FF))
            }
            .foregroundStyle(.black)
            .frame(width: 760)
            .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 40, style: .continuous))
            .position(x: Canvas.width / 2, y: 560)
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func accessHook() -> some View {
        page {
            accessPrompt(dim: 0)
            VStack(spacing: 18) {
                box("why does my keyboard need to read everything I type?? 😳", 60)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1150)
        }
    }

    static func accessDontGive() -> some View {
        page {
            lilac
            VStack(spacing: 18) {
                box("fair. so don't give it.", 58, red, .white)
                box("paste your text in the app, fix it, copy it out", 46)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 330)
            SlidesTrust.screen("fix-grammar-result", width: 700)
                .position(x: Canvas.safe.midX, y: 1040)
        }
    }

    static func accessChoice() -> some View {
        page {
            accessPrompt(dim: 0.7)
            VStack(spacing: 22) {
                box("normal typing works without it too ✅", 52)
                box("AI inside the keyboard? your call, not theirs", 52, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 900)
            brand(y: 1340, dark: true)
        }
    }

    // MARK: - Own Key (hooks 11 and 13)
    //
    // Aimed at Sri Lanka, India, Pakistan and Brazil, where Own Key is on the
    // $0.99 price level (about ₹99 in India), so the slides say "about $1/month"
    // and the app crop leaves out the US price column.

    /// The paywall's "Or bring your own AI key" heading and Own Key card, without the price.
    static func ownKeyCard(width: CGFloat) -> some View {
        let path = "Marketing/TikTok/Slideshows/app-screens/paywall-own-key.png"
        let scale = 1206.0 / 721.0                       // pixels per point in the screenshot
        let rect = CGRect(x: 50 * scale, y: 800 * scale, width: 466 * scale, height: 198 * scale)
        return Group {
            if let image = NSImage(contentsOfFile: path),
               let cg = image.cgImage(forProposedRect: nil, context: nil, hints: nil),
               let crop = cg.cropping(to: rect) {
                Image(decorative: crop, scale: 1)
                    .resizable()
                    .frame(width: width, height: width * rect.height / rect.width)
            } else {
                Color.red.frame(width: width, height: width * 0.7)
            }
        }
        .padding(.horizontal, 10)
        .background(Color(hex: 0xF7F5FE))
        .clipShape(RoundedRectangle(cornerRadius: 40, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 40, style: .continuous).stroke(Color(hex: 0x6A4CFF), lineWidth: 6))
        .shadow(color: .black.opacity(0.2), radius: 24, y: 10)
    }

    /// Calm drawn background: a soft night sky.
    private static var calmNight: some View {
        LinearGradient(colors: [Color(hex: 0x14203F), Color(hex: 0x2C2F66), Color(hex: 0x4D3F7A)],
                       startPoint: .top, endPoint: .bottom)
    }

    static func keyHook() -> some View {
        page {
            calmNight
            Text("🤖💸").font(.system(size: 220)).position(x: Canvas.width / 2, y: 520)
            VStack(spacing: 18) {
                box("paying for AI every month? 🤨", 62)
                box("what if the AI part was free", 54, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1050)
        }
    }

    static func keyFreeAI() -> some View {
        page {
            calmNight
            Text("🔑").font(.system(size: 220)).position(x: Canvas.width / 2, y: 520)
            VStack(spacing: 18) {
                box("Google gives you a free AI key", 58)
                box("takes a minute. no card needed", 50)
                box("so why pay someone else for AI?", 54, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1060)
        }
    }

    static func keyPrice() -> some View {
        page {
            lilac
            VStack(spacing: 18) {
                box("plug it into this keyboard 👇", 52)
                box("every tool for about $1/month. first week free", 48, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 330)
            ownKeyCard(width: 800)
                .position(x: Canvas.safe.midX, y: 840)
            Text("Free Google keys have daily limits.")
                .font(.system(size: 30, weight: .semibold)).foregroundStyle(.black.opacity(0.6))
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 1170)
            brand(y: 1320, dark: false)
        }
    }

    /// A drawn subscriptions list (no real brands).
    static func subsList(dim: Double) -> some View {
        let items: [(String, String)] = [("music", "🎵"), ("movies", "🎬"), ("cloud storage", "☁️"),
                                         ("gym", "🏋️"), ("another movies app", "📺"), ("news", "📰"),
                                         ("games", "🎮"), ("fitness app", "🏃"), ("language app", "🗣️")]
        return ZStack {
            LinearGradient(colors: [Color(hex: 0xF4F2FB), Color(hex: 0xE6E0F7)], startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 0) {
                Text("Subscriptions").font(.system(size: 60, weight: .bold)).padding(.bottom, 30)
                ForEach(items, id: \.0) { item in
                    HStack(spacing: 26) {
                        Text(item.1).font(.system(size: 46))
                            .frame(width: 84, height: 84)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        Text(item.0).font(.system(size: 42, weight: .medium))
                        Spacer()
                        Text("Renews monthly").font(.system(size: 30)).foregroundStyle(.black.opacity(0.5))
                    }
                    .padding(.vertical, 14)
                }
            }
            .foregroundStyle(.black)
            .padding(.horizontal, 70)
            .frame(width: Canvas.width, alignment: .leading)
            .position(x: Canvas.width / 2, y: 640)
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func subsHook() -> some View {
        page {
            subsList(dim: 0.15)
            VStack(spacing: 18) {
                box("9 subscriptions 😵", 62)
                box("not adding a 10th one for AI", 56, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1390)
        }
    }

    static func subsWhatIf() -> some View {
        page {
            subsList(dim: 0.6)
            VStack(spacing: 18) {
                box("ok but… Google already gives you AI for free", 56)
                box("you just need the key 🔑", 54, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 960)
        }
    }

    static func subsPrice() -> some View {
        page {
            lilac
            VStack(spacing: 18) {
                box("so this keyboard just uses yours", 52)
                box("about $1/month. first week free. that's it.", 48, red, .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 330)
            ownKeyCard(width: 800)
                .position(x: Canvas.safe.midX, y: 840)
            Text("Free Google keys have daily limits.")
                .font(.system(size: 30, weight: .semibold)).foregroundStyle(.black.opacity(0.6))
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 1170)
            brand(y: 1320, dark: false)
        }
    }
}
