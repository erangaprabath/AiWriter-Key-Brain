//
//  Shots.swift
//  Key Brain — App Store screenshot renderer (macOS command-line tool)
//
//  iPhone 6.9" screenshots (1320 × 2868), drawn with SwiftUI in the same
//  style as the existing set: headline on top, app mock-up below, light and
//  dark backgrounds alternating. Reuses Ink colours from the TikTok renderer.
//

import SwiftUI

enum Shot {
    static let width: CGFloat = 1320
    static let height: CGFloat = 2868
}

// MARK: - Background and headline

struct ShotBackground: View {
    let dark: Bool

    var body: some View {
        ZStack {
            if dark {
                Ink.background
                Circle().fill(Ink.violet.opacity(0.5)).frame(width: 1300, height: 1300)
                    .blur(radius: 260).offset(x: -200, y: -1000)
                Circle().fill(Ink.pink.opacity(0.18)).frame(width: 1100, height: 1100)
                    .blur(radius: 260).offset(x: 380, y: 900)
            } else {
                LinearGradient(colors: [Color(hex: 0xECE7FF), Color(hex: 0xF7F5FC), Color(hex: 0xF4F0FA)],
                               startPoint: .top, endPoint: .bottom)
                Circle().fill(Ink.violet.opacity(0.16)).frame(width: 1300, height: 1300)
                    .blur(radius: 240).offset(y: -1150)
                Circle().fill(Ink.pink.opacity(0.10)).frame(width: 1000, height: 1000)
                    .blur(radius: 240).offset(x: 400, y: 1100)
            }
        }
        .frame(width: Shot.width, height: Shot.height)
    }
}

struct ShotHeader: View {
    let line1: String
    let line2: String
    let subtitle: String
    let dark: Bool

    var body: some View {
        VStack(spacing: 26) {
            VStack(spacing: 0) {
                Text(line1).foregroundStyle(dark ? Color.white : Ink.paperText)
                Text(line2).foregroundStyle(dark ? Ink.violetBright : Ink.violet)
            }
            .font(.system(size: 108, weight: .heavy))
            .multilineTextAlignment(.center)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            Text(subtitle)
                .font(.system(size: 46, weight: .medium))
                .foregroundStyle(dark ? Ink.muted : Ink.paperMuted)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: 1080)
        }
        .padding(.top, 190)
        .frame(width: Shot.width)
    }
}

/// An iPhone frame around a 390 × 844 pt screen, scaled up.
struct ShotPhone<Screen: View>: View {
    let scale: CGFloat
    @ViewBuilder var screen: Screen

    var body: some View {
        screen
            .frame(width: 390, height: 844)
            .background(Ink.paper)
            .clipShape(RoundedRectangle(cornerRadius: 50, style: .continuous))
            .padding(12)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 60, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 60, style: .continuous)
                    .fill(Ink.violet.opacity(0.35)).blur(radius: 40).offset(y: 24)
            )
            .scaleEffect(scale, anchor: .top)
            .frame(width: 414 * scale, height: 868 * scale, alignment: .top)
    }
}

/// Small grey/violet icon tile used in lists (no third-party logos).
struct ShotIcon: View {
    let symbol: String
    var size: CGFloat = 40
    var active = true

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(active ? Ink.violet : Color(hex: 0xA8A3B8))
            .frame(width: size, height: size)
            .background(active ? Color(hex: 0xF1EEFF) : Color(hex: 0xF0EEF5),
                        in: RoundedRectangle(cornerRadius: size * 0.28, style: .continuous))
    }
}

// MARK: - Shared phone pieces (iPhone points)

struct ShotStatusBar: View {
    var dark = false
    var body: some View {
        HStack {
            Text("9:41").font(.system(size: 16, weight: .semibold))
            Spacer()
            Image(systemName: "cellularbars"); Image(systemName: "wifi"); Image(systemName: "battery.100")
        }
        .font(.system(size: 14, weight: .semibold))
        .foregroundStyle(dark ? .white : Ink.paperText)
        .padding(.horizontal, 30)
        .frame(height: 50)
        .overlay(Capsule().fill(Color.black).frame(width: 120, height: 34))
    }
}

struct ShotChatHeader: View {
    var name = "Manager"
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "chevron.left").font(.system(size: 18, weight: .semibold)).foregroundStyle(Ink.violet)
            Text(String(name.prefix(1)))
                .font(.system(size: 16, weight: .heavy)).foregroundStyle(.white)
                .frame(width: 36, height: 36).background(Ink.violet, in: Circle())
            VStack(alignment: .leading, spacing: 1) {
                Text(name).font(.system(size: 16, weight: .bold)).foregroundStyle(Ink.paperText)
                Text("online").font(.system(size: 12)).foregroundStyle(Ink.paperMuted)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .overlay(alignment: .bottom) { Rectangle().fill(Color(hex: 0xE2DEEC)).frame(height: 1) }
    }
}

struct ShotBubble: View {
    let text: String
    var outgoing = false
    var highlighted = false

    var body: some View {
        HStack {
            if outgoing { Spacer(minLength: 60) }
            Text(text)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(outgoing ? .white : Ink.paperText)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(outgoing ? Ink.violet : Color(hex: 0xE9E6F1),
                            in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(highlighted ? Ink.violet : .clear, lineWidth: 2.5)
                )
            if !outgoing { Spacer(minLength: 60) }
        }
    }
}
