//
//  SplashViewComponents.swift
//  AiWriter — Features/Splash
//

import SwiftUI

// MARK: - Background

/// White, matching the app icon and the system launch screen, so the hand-off
/// from tapping the icon is seamless.
struct SplashBackgroundView: View {
    var body: some View {
        ZStack {
            Color.white
            Theme.canvasGlow.opacity(0.7)
        }
        .ignoresSafeArea()
    }
}

// MARK: - Logo + tagline

struct SplashLogoView: View {
    let revealedKeys: Int
    let aiLit: Bool

    var body: some View {
        BrandLogo(size: 128, revealed: revealedKeys, aiLit: aiLit)
    }
}

struct SplashTaglineView: View {
    let isShown: Bool

    var body: some View {
        Text("Your AI writing keyboard")
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Theme.textSecondary)
            .opacity(isShown ? 1 : 0)
            .offset(y: isShown ? 0 : 6)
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
