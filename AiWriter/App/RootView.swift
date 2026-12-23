//
//  RootView.swift
//  AiWriter
//
//  Launch flow: splash → (first launch) welcome → intro → paywall → key setup (Own Key
//  plan only) → AI consent → keyboard setup → home. The paywall can be closed:
//  new users still get three free rewrites in the app, and it comes back when
//  they try the next one (FirstWinGate).
//  The keyboard's AI tools still need a plan (KeyboardViewModel.aiLock).
//

import SwiftUI

enum AppStage: Equatable {
    case splash, welcome, onboarding, paywall, ownKeySetup, aiConsent, keyboardGuide, main
}

struct RootView: View {
    @AppStorage("didCompleteOnboarding") private var didCompleteOnboarding = false
    @AppStorage("didSeeKeyboardGuide") private var didSeeKeyboardGuide = false
    /// On from the end of the intro until the paywall (and key setup) is behind
    /// them, so people who already used the app never get it at launch.
    @AppStorage("introPlanPending") private var introPlanPending = false
    @ObservedObject private var language = AppLanguageCenter.shared
    /// "Later" in the key setup: don't ask again until the next launch.
    @State private var didOfferOwnKeySetup = false

    @State private var stage: AppStage = .splash

    var body: some View {
        ZStack {
            Group {
                switch stage {
                case .splash:
                    SplashView { _ in advance(from: .splash) }
                case .welcome:
                    WelcomeView(onContinue: { advance(from: .welcome) }, onSkip: skipIntro)
                case .onboarding:
                    OnboardingView {
                        didCompleteOnboarding = true
                        introPlanPending = true
                        advance(from: .onboarding)
                    }
                case .paywall:
                    PaywallView(isIntro: true) { advance(from: .paywall) }
                case .ownKeySetup:
                    OwnKeySetupView {
                        didOfferOwnKeySetup = true
                        advance(from: .ownKeySetup)
                    }
                case .aiConsent:
                    AIConsentView(context: .onboarding) { advance(from: .aiConsent) }
                case .keyboardGuide:
                    KeyboardGuideView {
                        didSeeKeyboardGuide = true
                        advance(from: .keyboardGuide)
                    }
                case .main:
                    MainTabView(offersOwnKeySetup: !didOfferOwnKeySetup)
                }
            }
            // A new language rebuilds the current screen so every string,
            // including ones view models made earlier, is in that language.
            .id(language.code)
            .transition(.opacity)
        }
        .environment(\.locale, language.locale)
        .environment(\.layoutDirection, language.layoutDirection)
        .preferredColorScheme(.light)
    }

    /// Design checks that open one onboarding step go straight to it.
    private static var skipsWelcome: Bool {
        #if DEBUG
        ProcessInfo.processInfo.environment["KB_ONBOARDING_STEP"] != nil
        #else
        false
        #endif
    }

    /// "Skip for now" on the Welcome screen: on without the questions.
    private func skipIntro() {
        didCompleteOnboarding = true
        introPlanPending = true
        advance(from: .onboarding)
    }

    private func advance(from current: AppStage) {
        withAnimation(.easeInOut(duration: 0.35)) {
            stage = nextStage(after: current)
        }
    }

    /// Skips any step the user has already done.
    private func nextStage(after current: AppStage) -> AppStage {
        let order: [AppStage] = [.splash, .welcome, .onboarding, .paywall, .ownKeySetup, .aiConsent, .keyboardGuide, .main]
        let start = (order.firstIndex(of: current) ?? 0) + 1
        for candidate in order[start...] {
            switch candidate {
            case .welcome where didCompleteOnboarding || Self.skipsWelcome: continue
            case .onboarding where didCompleteOnboarding: continue
            case .paywall where !introPlanPending || SubscriptionManager.shared.hasAccess: continue
            case .ownKeySetup where !introPlanPending || !SubscriptionManager.shared.needsOwnKey: continue
            case .aiConsent where AppSettingsStore.shared.aiConsent != .unknown: continue
            case .keyboardGuide where didSeeKeyboardGuide: continue
            default:
                if candidate != .welcome && candidate != .onboarding && candidate != .paywall && candidate != .ownKeySetup { introPlanPending = false }
                return candidate
            }
        }
        return .main
    }
}

struct MainTabView: View {
    @ObservedObject private var consent = AIConsentCenter.shared
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @ObservedObject private var firstWin = FirstWinGate.shared
    @State private var showsOwnKeySetup = false
    /// False right after "Later" in the first-launch key setup.
    var offersOwnKeySetup = true

    var body: some View {
        TabView {
            AIWriterView()
                .tabItem { Label("Write", systemImage: "square.and.pencil") }

            KeyboardToolsView()
                .tabItem { Label("Tools", systemImage: "square.grid.2x2") }

            KeyboardSettingsView()
                .tabItem { Label("Keyboard", systemImage: "keyboard") }

            SettingsView(showsDone: false)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Theme.ink)
        .preferredColorScheme(.light)
        .sheet(isPresented: $consent.isPresentingPrompt) {
            AIConsentView(context: .prompt)
        }
        // The free rewrites are used up and there's no plan yet.
        .sheet(isPresented: $firstWin.isPresentingPaywall) {
            PaywallView()
        }
        // Own Key plan with no key yet: help them add one first.
        .sheet(isPresented: $showsOwnKeySetup) {
            OwnKeySetupView { showsOwnKeySetup = false }
        }
        .task { if offersOwnKeySetup { checkOwnKeySetup() } }
        .onChange(of: subscriptions.plan) { _, _ in checkOwnKeySetup() }
    }

    private func checkOwnKeySetup() {
        if subscriptions.needsOwnKey { showsOwnKeySetup = true }
    }
}

#Preview {
    RootView()
}
