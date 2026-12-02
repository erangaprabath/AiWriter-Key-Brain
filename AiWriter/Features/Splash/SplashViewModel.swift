//
//  SplashViewModel.swift
//  AiWriter — Features/Splash
//
//  Plays the logo intro while resolving launch info (Pro status), then hands
//  the result to the root flow.
//

import SwiftUI
import Combine

// MARK: - Models

struct SplashLaunch: Equatable {
    let isPro: Bool
}

// MARK: - State Enums

enum SplashLaunchState {
    case loading
    case data(SplashLaunch)
    case failure(Error)
}

// MARK: - ViewState

struct SplashViewState {
    var launch: SplashLaunchState = .loading
    /// Logo keys shown so far (0…KeyboardGlyph.keyCount).
    var revealedKeys: Int = 0
    var aiLit: Bool = false
    var showTagline: Bool = false
}

// MARK: - ViewModel

@MainActor
final class SplashViewModel: ObservableObject {

    @Published var viewState = SplashViewState()

    /// Never hold the user on the splash longer than this for a network check.
    private let launchCheckTimeout: Duration = .milliseconds(1500)

    /// Runs the intro and the launch check together; returns when both finish.
    func start(reduceMotion: Bool) async -> SplashLaunch {
        async let launch = resolveLaunch()
        await playIntro(reduceMotion: reduceMotion)
        return await launch
    }

    // MARK: - Intro

    private func playIntro(reduceMotion: Bool) async {
        if reduceMotion {
            viewState.revealedKeys = KeyboardGlyph.keyCount
            viewState.aiLit = true
            viewState.showTagline = true
            try? await Task.sleep(for: .milliseconds(700))
            return
        }

        try? await Task.sleep(for: .milliseconds(150))
        for key in 1...KeyboardGlyph.keyCount {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.7)) {
                viewState.revealedKeys = key
            }
            try? await Task.sleep(for: .milliseconds(70))
        }
        withAnimation(.easeOut(duration: 0.35)) { viewState.aiLit = true }
        try? await Task.sleep(for: .milliseconds(120))
        withAnimation(.easeOut(duration: 0.3)) { viewState.showTagline = true }
        try? await Task.sleep(for: .milliseconds(650))
    }

    // MARK: - Launch check

    private func resolveLaunch() async -> SplashLaunch {
        let cached = SplashLaunch(isPro: AppSettingsStore.shared.isPro)
        guard RevenueCatConfig.isConfigured else {
            viewState.launch = .data(cached)
            return cached
        }

        do {
            let isPro = try await withThrowingTaskGroup(of: Bool.self) { group in
                group.addTask { @MainActor in
                    _ = try await SubscriptionManager.shared.customerInfo()
                    return SubscriptionManager.shared.isPro
                }
                group.addTask { [launchCheckTimeout] in
                    try await Task.sleep(for: launchCheckTimeout)
                    throw SplashError.timedOut
                }
                defer { group.cancelAll() }
                return try await group.next() ?? cached.isPro
            }
            let launch = SplashLaunch(isPro: isPro)
            viewState.launch = .data(launch)
            return launch
        } catch {
            // Offline or slow: carry on with what we last knew.
            viewState.launch = .failure(error)
            return cached
        }
    }
}

enum SplashError: LocalizedError {
    case timedOut

    var errorDescription: String? { String(localized: "Couldn't reach the server. You can still write offline.") }
}
