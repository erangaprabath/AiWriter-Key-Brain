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

/// The intro, step by step.
enum SplashKeyState {
    /// Not there yet: the system launch screen is an empty white page.
    case hidden
    /// Up, waiting.
    case resting
    /// Pushed down.
    case pressed
    /// Let go: it jumps up and the tools fly out.
    case released
    /// Its eyes look down at the name.
    case reading
}

/// The name, typed letter by letter behind a cursor.
struct SplashTitle: Equatable {
    /// Brand name: never translated, always in capitals.
    let name = "KIVO"
    /// Letters typed so far.
    var typedCount = 0
    var hasCursor = false
}

/// A tool that flies out of the key when it's pressed, falls and stays on the
/// floor around it.
struct SplashTool: Identifiable {
    /// Where it is at one moment, from the middle of the key.
    struct Pose {
        /// The spot on the floor right under it.
        var floor = CGPoint.zero
        /// How far above that spot it is.
        var height: CGFloat = 0
        var angle: Double = 0
        var scale: CGFloat = 0
    }

    let mode: RefineMode
    let landing: CGPoint
    let peak: CGFloat
    let flight: Double
    let delay: Double
    let tilt: Double
    var id: String { mode.rawValue }

    static let all = [
        SplashTool(mode: .transliterate, landing: CGPoint(x: -126, y: -54), peak: 226, flight: 0.70, delay: 0.00, tilt: -14),
        SplashTool(mode: .improve, landing: CGPoint(x: 152, y: 6), peak: 212, flight: 0.68, delay: 0.03, tilt: -10),
        SplashTool(mode: .grammar, landing: CGPoint(x: 122, y: -68), peak: 150, flight: 0.56, delay: 0.06, tilt: 12),
        SplashTool(mode: .rephrase, landing: CGPoint(x: -124, y: 88), peak: 172, flight: 0.62, delay: 0.05, tilt: -8),
        SplashTool(mode: .friendly, landing: CGPoint(x: -151, y: 14), peak: 116, flight: 0.50, delay: 0.10, tilt: 9),
        SplashTool(mode: .summarize, landing: CGPoint(x: 124, y: 76), peak: 104, flight: 0.50, delay: 0.13, tilt: 15)
    ]

    /// Thrown up, pulled down, then two small bounces.
    func pose(at time: Double) -> Pose {
        let time = time - delay
        guard time > 0 else { return Pose() }
        let part = min(time / flight, 1)
        let direction: Double = landing.x < 0 ? -1 : 1
        return Pose(floor: CGPoint(x: landing.x * part, y: landing.y * part),
                    height: height(at: time),
                    angle: tilt + direction * 300 * (part - 1),
                    scale: 0.4 + 0.6 * min(part / 0.3, 1))
    }

    private func height(at time: Double) -> CGFloat {
        var start = 0.0, length = flight, top = peak
        for bounce in [0.42, 0.24, 0] {
            if time < start + length {
                let part = (time - start) / length
                return top * 4 * part * (1 - part)
            }
            start += length
            // The same pull: a bounce half as long is a quarter as high.
            length = flight * bounce
            top = peak * bounce * bounce * 0.8
        }
        return 0
    }
}

// MARK: - ViewState

struct SplashViewState {
    var launch: SplashLaunchState = .loading
    var key: SplashKeyState = .hidden
    /// The 3D key has been drawn and can show itself.
    var isKeyDrawn = false
    /// When the tools flew out of the key; nil before.
    var toolsStart: Date?
    var title = SplashTitle()
    var showsStatus = false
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

    func keyDrawn() { viewState.isKeyDrawn = true }

    /// Waits for the 3D key, but not for long: the app must always open.
    private func waitForKey() async {
        let start = ContinuousClock.now
        while !viewState.isKeyDrawn, ContinuousClock.now - start < .seconds(1), !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(10))
        }
    }

    private func playIntro(reduceMotion: Bool) async {
        await waitForKey()
        if reduceMotion {
            viewState.key = .released
            viewState.toolsStart = .distantPast
            viewState.title.typedCount = viewState.title.name.count
            viewState.showsStatus = true
            try? await Task.sleep(for: .milliseconds(700))
            return
        }

        withAnimation(.spring(response: 0.32, dampingFraction: 0.68)) { viewState.key = .resting }
        try? await Task.sleep(for: .milliseconds(420))
        viewState.key = .pressed
        try? await Task.sleep(for: .milliseconds(260))
        viewState.toolsStart = .now
        viewState.key = .released
        // Typing starts as the first tools land.
        try? await Task.sleep(for: .milliseconds(520))
        withAnimation(.easeOut(duration: 0.3)) { viewState.showsStatus = true }
        await typeTitle()
    }

    /// The name, as if someone types it on the key. Follows the clock, so a
    /// busy launch skips ahead instead of taking longer.
    private func typeTitle() async {
        let total = viewState.title.name.count
        let letter = 0.085
        viewState.title.hasCursor = true
        let start = ContinuousClock.now
        while viewState.title.typedCount < total, !Task.isCancelled {
            let typed = min(Int((ContinuousClock.now - start) / .seconds(letter)), total)
            if typed != viewState.title.typedCount { viewState.title.typedCount = typed }
            try? await Task.sleep(for: .milliseconds(8))
        }
        viewState.key = .reading
        for isLit in [true, false, true, false] {
            viewState.title.hasCursor = isLit
            try? await Task.sleep(for: .milliseconds(170))
        }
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
