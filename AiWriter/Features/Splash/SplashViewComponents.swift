//
//  SplashViewComponents.swift
//  AiWriter — Features/Splash
//

import SwiftUI

// MARK: - Background

/// The same soft colors as every other screen. The system launch screen is
/// white, so they fade in over white, together with the key.
struct SplashBackgroundView: View {
    let isShown: Bool

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            GlassBackdrop().opacity(isShown ? 1 : 0)
        }
        .animation(.easeOut(duration: 0.4), value: isShown)
    }
}

// MARK: - Key

private enum SplashLayout {
    /// The character's square; the key itself fills about two thirds of it.
    static let key: CGFloat = 256
    /// From the middle of the screen to the name.
    static let title: CGFloat = 130
}

/// The key character gets pressed, jumps back up and reads along.
struct SplashKeyView: View {
    let key: SplashKeyState
    let onDrawn: () -> Void

    var body: some View {
        GeometryReader { screen in
            KeyCharacterView(mood: mood, size: SplashLayout.key, onDrawn: onDrawn)
                .scaleEffect(key == .hidden ? 0.7 : 1)
                .opacity(key == .hidden ? 0 : 1)
                .position(x: screen.size.width / 2, y: screen.size.height / 2)
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var mood: KeyMood {
        switch key {
        case .hidden, .resting: return .ready
        case .pressed:  return .pressed
        case .released: return .pop
        case .reading:  return .read
        }
    }
}

// MARK: - Tools

/// The tools as little keys: they fly out of the big one, fall and stay on the
/// floor around it.
struct SplashToolsView: View {
    let tools: [SplashTool]
    let start: Date?

    var body: some View {
        GeometryReader { screen in
            TimelineView(.animation(paused: start == nil)) { context in
                let time = start.map { context.date.timeIntervalSince($0) } ?? 0
                ZStack {
                    ForEach(tools) { tool in
                        SplashToolKey(mode: tool.mode, pose: tool.pose(at: time))
                            .position(x: screen.size.width / 2, y: screen.size.height / 2)
                    }
                }
            }
        }
        .ignoresSafeArea()
        // Left and right stay put in right-to-left languages, like the logo.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

private struct SplashToolKey: View {
    let mode: RefineMode
    let pose: SplashTool.Pose

    private static let size: CGFloat = 42
    private static let edge: CGFloat = 5

    var body: some View {
        let tint = mode.iconTint(dark: false)
        let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)
        let isAir = min(pose.height / 120, 1)
        ZStack {
            // Its shadow stays on the floor: small and faint while it's high up.
            Ellipse()
                .fill(KeyMarkPalette.onLight.shadow)
                .frame(width: Self.size * 1.05, height: Self.size * 0.42)
                .scaleEffect(1 - 0.5 * isAir)
                .opacity(0.8 - 0.6 * isAir)
                .offset(x: pose.floor.x, y: pose.floor.y + Self.size * 0.44)

            ToolIcon(mode: mode, size: 23, color: tint)
                .frame(width: Self.size, height: Self.size)
                .background(tint.opacity(0.10), in: shape)
                .background(Color.white, in: shape)
                .background {
                    shape.fill(tint.opacity(0.55)).background(Color.white, in: shape).offset(y: Self.edge)
                }
                .rotationEffect(.degrees(pose.angle))
                .offset(x: pose.floor.x, y: pose.floor.y - pose.height)
        }
        .scaleEffect(pose.scale)
        .opacity(pose.scale == 0 ? 0 : 1)
    }
}

// MARK: - Name

struct SplashTitleView: View {
    let title: SplashTitle

    var body: some View {
        SplashTypedLine(text: title.name, count: title.typedCount, color: Theme.textPrimary, hasCursor: title.hasCursor)
            .font(BrandFont.wordmark(size: 42))
            .tracking(1.5)
            // Hangs below the key, which sits in the middle of the screen.
            .fixedSize(horizontal: false, vertical: true)
            .frame(height: 0, alignment: .top)
            .offset(y: SplashLayout.title)
            .frame(maxHeight: .infinity)
            .ignoresSafeArea()
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: title.name))
    }
}

/// A line with only its first letters showing and a cursor behind them. The
/// rest is there but clear, so the letters never move while it's typed.
private struct SplashTypedLine: View {
    let text: String
    let count: Int
    let color: Color
    let hasCursor: Bool

    var body: some View {
        // The clear bar in front keeps the finished line centered.
        Text(part("|", .clear) + part(text.prefix(count), color)
            + part("|", hasCursor ? Theme.accent : .clear) + part(text.dropFirst(count), .clear))
    }

    private func part(_ text: Substring, _ color: Color) -> AttributedString {
        var part = AttributedString(text)
        part.foregroundColor = color
        return part
    }
}

// MARK: - Launch status (loading / data / failure)

struct SplashLaunchStatusView: View {
    let state: SplashLaunchState

    var body: some View {
        switch state {
        case .loading:
            SplashLaunchLoadingView()
        case .data(let launch):
            SplashLaunchDataView(launch: launch)
        case .failure(let error):
            SplashLaunchFailureView(error: error)
        }
    }
}

private struct SplashLaunchLoadingView: View {
    var body: some View {
        ProgressView()
            .controlSize(.small)
            .tint(Theme.textTertiary)
            .frame(height: 24)
    }
}

private struct SplashLaunchDataView: View {
    let launch: SplashLaunch

    var body: some View {
        Group {
            if launch.isPro {
                Label("Pro", systemImage: "crown.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12).padding(.vertical, 5)
                    .background(Theme.proGradient, in: Capsule())
            } else {
                Color.clear
            }
        }
        .frame(height: 24)
        .transition(.opacity)
    }
}

private struct SplashLaunchFailureView: View {
    let error: Error

    var body: some View {
        Label(error.localizedDescription, systemImage: "wifi.slash")
            .font(.caption)
            .foregroundStyle(Theme.textSecondary)
            .multilineTextAlignment(.center)
            .frame(minHeight: 24)
            .transition(.opacity)
    }
}
