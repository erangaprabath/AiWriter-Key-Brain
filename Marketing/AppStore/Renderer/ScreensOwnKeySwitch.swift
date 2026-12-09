//
//  ScreensOwnKeySwitch.swift
//  Key Brain — App Store screenshot renderer
//
//  "Use your own AI key" and "Switch AI from the keyboard". Google Gemini and
//  ChatGPT appear by name only, with neutral SF Symbols: no third-party logos
//  in store marketing.
//

import SwiftUI

// MARK: - Own AI key

struct OwnKeyShot: View {
    var body: some View {
        ZStack(alignment: .top) {
            ShotBackground(dark: false)
            VStack(spacing: 0) {
                ShotHeader(line1: "Use your own", line2: "AI key",
                           subtitle: "Add a Google Gemini or ChatGPT key and choose the model you want.", dark: false)
                ShotPhone(scale: 2.55) { screen }
                    .padding(.top, 70)
            }
        }
        .frame(width: Shot.width, height: Shot.height, alignment: .top)
        .clipped()
    }

    var screen: some View {
        VStack(alignment: .leading, spacing: 0) {
            ShotStatusBar()
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold))
                    Text(T("Settings")).font(.system(size: 17))
                }
                .foregroundStyle(Ink.violet)
                Text(T("Your own AI key"))
                    .font(.system(size: 30, weight: .heavy))
                    .foregroundStyle(Ink.paperText)
                providerTabs
                card(title: T("AI TOOLS USE")) {
                    engineRow(symbol: "sparkles", title: "Key Brain AI", detail: T("Included with Key Brain"), selected: false)
                    divider
                    engineRow(symbol: "sparkle", title: "Google Gemini", detail: "gemini-3.5-flash-lite", selected: true)
                    divider
                    engineRow(symbol: "bubble.left.fill", title: "ChatGPT (OpenAI)", detail: "gpt-6.1-terra", selected: false)
                }
                card(title: T("CHOOSE A MODEL")) {
                    modelRow("gemini-3.5-flash-lite", note: T("Recommended"), selected: true)
                    divider
                    modelRow("gemini-flash-latest", note: T("Fastest"), selected: false)
                    divider
                    modelRow("gemini-4-hydrogen", note: T("Best writing"), selected: false)
                }
                card(title: T("API KEY")) {
                    HStack(spacing: 12) {
                        ShotIcon(symbol: "key.fill", size: 36)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(T("Saved key ending in %@").replacingOccurrences(of: "%@", with: "8F2c"))
                                .font(.system(size: 15, weight: .semibold)).foregroundStyle(Ink.paperText)
                            Text(T("Checked and working"))
                                .font(.system(size: 12)).foregroundStyle(Color(hex: 0x16A34A))
                        }
                        Spacer(minLength: 4)
                        Text(T("Replace"))
                            .font(.system(size: 13, weight: .bold)).foregroundStyle(Ink.violet)
                    }
                    .padding(.horizontal, 14).frame(height: 60)
                }
                HStack(spacing: 12) {
                    ShotIcon(symbol: "lock.fill", size: 38)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(T("Kept on this device"))
                            .font(.system(size: 15, weight: .bold)).foregroundStyle(Ink.paperText)
                        Text(T("Your key stays on your iPhone, in the Keychain."))
                            .font(.system(size: 13)).foregroundStyle(Ink.paperMuted)
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .padding(.horizontal, 18)
            .padding(.top, 4)
            Spacer(minLength: 0)
        }
    }

    private var providerTabs: some View {
        HStack(spacing: 4) {
            tab("Google Gemini", selected: true)
            tab("ChatGPT", selected: false)
        }
        .padding(4)
        .background(Color(hex: 0xE9E6F1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private func tab(_ title: String, selected: Bool) -> some View {
        VStack(spacing: 1) {
            Text(title).font(.system(size: 14, weight: .bold)).foregroundStyle(Ink.paperText)
            Label(T("Connected"), systemImage: "checkmark.circle.fill")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: 0x16A34A))
        }
        .frame(maxWidth: .infinity).frame(height: 46)
        .background(selected ? Color.white : .clear, in: RoundedRectangle(cornerRadius: 11, style: .continuous))
        .compositingGroup().shadow(color: .black.opacity(selected ? 0.06 : 0), radius: 4, y: 2)
    }

    private func card<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 12, weight: .bold)).tracking(0.6)
                .foregroundStyle(Ink.paperMuted)
                .padding(.leading, 4)
            VStack(spacing: 0) { content() }
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var divider: some View {
        Rectangle().fill(Color(hex: 0xEEEBF4)).frame(height: 1).padding(.leading, 62)
    }

    private func engineRow(symbol: String, title: String, detail: String, selected: Bool) -> some View {
        HStack(spacing: 12) {
            ShotIcon(symbol: symbol, size: 36)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Ink.paperText)
                Text(detail)
                    .font(.system(size: 12, design: symbol == "sparkles" ? .default : .monospaced))
                    .foregroundStyle(Ink.paperMuted)
            }
            Spacer(minLength: 4)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 22))
                .foregroundStyle(selected ? Ink.violet : Color(hex: 0xD5D1E0))
        }
        .padding(.horizontal, 14).frame(height: 60)
    }

    private func modelRow(_ name: String, note: String, selected: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: selected ? "largecircle.fill.circle" : "circle")
                .font(.system(size: 20))
                .foregroundStyle(selected ? Ink.violet : Color(hex: 0xD5D1E0))
                .frame(width: 36)
            Text(name).font(.system(size: 13, weight: .semibold, design: .monospaced)).foregroundStyle(Ink.paperText)
                .lineLimit(1).minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Text(note)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(selected ? Ink.violet : Ink.paperMuted)
                .padding(.horizontal, 8).padding(.vertical, 4)
                .background(selected ? Color(hex: 0xF1EEFF) : Color(hex: 0xF4F2F8), in: Capsule())
                .fixedSize()
        }
        .padding(.horizontal, 14).frame(height: 50)
    }
}

// MARK: - Switch AI from the keyboard

struct SwitchAIShot: View {
    var body: some View {
        ZStack(alignment: .top) {
            ShotBackground(dark: true)
            VStack(spacing: 0) {
                ShotHeader(line1: "Switch AI", line2: "from the keyboard",
                           subtitle: "Key Brain AI, Gemini or ChatGPT, one tap away in any app.", dark: true)
                ShotPhone(scale: 2.55) { screen }
                    .padding(.top, 70)
            }
        }
        .frame(width: Shot.width, height: Shot.height, alignment: .top)
        .clipped()
    }

    var screen: some View {
        VStack(spacing: 0) {
            ShotStatusBar()
            ShotChatHeader(name: "Team")
            VStack(spacing: 8) {
                Spacer(minLength: 0)
                ShotBubble(text: "Great work on the demo today 🎉")
                ShotBubble(text: "Thanks! Happy it went well", outgoing: true)
                ShotBubble(text: "Can you send the report today?")
                ShotBubble(text: "Before 5 if possible 🙏")
            }
            .padding(14)
            ShotField(text: "mama report eka 4.30 venakota yawannam")
            panel
        }
    }

    private var panel: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left").font(.system(size: 10, weight: .bold))
                    Image(systemName: "keyboard").font(.system(size: 14))
                }
                .foregroundStyle(Ink.paperText)
                .padding(.horizontal, 10).frame(height: 28)
                .background(Color.white, in: Capsule())
                BrandMark(size: 26)
                Spacer()
                ShotCategories(selected: "Rewrite")
            }
            engineCard
            toolGrid
            Capsule().fill(Ink.paperText.opacity(0.85)).frame(width: 130, height: 5).padding(.top, 4)
        }
        .padding(.horizontal, 8).padding(.top, 8).padding(.bottom, 8)
        .background(Color(hex: 0xE9E6F1))
    }

    private var engineCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("AI tools use")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Ink.paperMuted)
                Spacer(minLength: 4)
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 9, weight: .bold))
                    Text("Gemini").font(.system(size: 11, weight: .bold))
                    Image(systemName: "xmark").font(.system(size: 8, weight: .heavy))
                }
                .foregroundStyle(Ink.violet)
                .padding(.horizontal, 9).frame(height: 24)
                .background(Color(hex: 0xF1EEFF), in: Capsule())
                .overlay(Capsule().stroke(Color(hex: 0xE2DEEC), lineWidth: 1))
            }
            VStack(spacing: 4) {
                engineRow("Key Brain AI", detail: "Included with Key Brain", mono: false, selected: false)
                engineRow("Gemini", detail: "gemini-flash-latest", mono: true, selected: true)
                engineRow("ChatGPT", detail: "gpt-6.1-terra", mono: true, selected: false)
            }
        }
        .padding(10)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Color(hex: 0xE2DEEC), lineWidth: 1))
    }

    private func engineRow(_ title: String, detail: String, mono: Bool, selected: Bool) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.system(size: 13, weight: .semibold)).foregroundStyle(Ink.paperText)
                Text(detail)
                    .font(.system(size: 10, design: mono ? .monospaced : .default))
                    .foregroundStyle(Ink.paperMuted)
            }
            Spacer(minLength: 4)
            Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 17))
                .foregroundStyle(selected ? Ink.violet : Color(hex: 0xD5D1E0))
        }
        .padding(.horizontal, 10).frame(height: 40)
        .background(selected ? Color(hex: 0xF1EEFF) : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var toolGrid: some View {
        let tools: [(String, String)] = [
            ("To English", "character.book.closed"), ("Fix Grammar", "checkmark.seal"),
            ("Improve", "wand.and.stars"), ("Rephrase", "arrow.triangle.2.circlepath"),
            ("Summarize", "text.alignleft"), ("Make Longer", "text.append")
        ]
        return LazyVGrid(columns: [GridItem(.flexible(), spacing: 6), GridItem(.flexible(), spacing: 6)], spacing: 6) {
            ForEach(tools, id: \.0) { tool in
                HStack(spacing: 6) {
                    Image(systemName: tool.1).font(.system(size: 13, weight: .semibold)).foregroundStyle(Ink.violet)
                    Text(tool.0).font(.system(size: 13, weight: .semibold)).foregroundStyle(Ink.paperText)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 10).frame(height: 38)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }
}
