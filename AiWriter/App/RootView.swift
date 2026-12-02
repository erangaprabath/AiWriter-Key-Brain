//
//  RootView.swift
//  AiWriter
//
//  Launch flow: splash → (first launch) intro → AI consent → keyboard setup →
//  paywall → home. The paywall can't be closed without an active trial or subscription;
//  a purchase or restore goes straight home. If access ends while the app is
//  open (trial over, subscription lapsed), the paywall comes back.
//

import SwiftUI

enum AppStage: Equatable {
    case splash, onboarding, aiConsent, keyboardGuide, paywall, main
}

struct RootView: View {
    @AppStorage("didCompleteOnboarding") private var didCompleteOnboarding = false
    @AppStorage("didSeeKeyboardGuide") private var didSeeKeyboardGuide = false
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @ObservedObject private var language = AppLanguageCenter.shared

    @State private var stage: AppStage = .splash

    var body: some View {
        ZStack {
            Group {
                switch stage {
                case .splash:
                    SplashView { _ in advance(from: .splash) }
                case .onboarding:
                    OnboardingView {
                        didCompleteOnboarding = true
                        advance(from: .onboarding)
                    }
                case .aiConsent:
                    AIConsentView(context: .onboarding) { advance(from: .aiConsent) }
                case .keyboardGuide:
                    KeyboardGuideView {
                        didSeeKeyboardGuide = true
                        advance(from: .keyboardGuide)
                    }
                case .paywall:
                    PaywallView(isRequired: true) {
                        withAnimation(.easeInOut(duration: 0.35)) { stage = .main }
                    }
                case .main:
                    MainTabView()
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
        .onChange(of: subscriptions.hasAccess) { _, hasAccess in
            // Trial ended or subscription lapsed while the app was open.
            if !hasAccess, stage == .main {
                withAnimation(.easeInOut(duration: 0.35)) { stage = .paywall }
            }
        }
    }

    private func advance(from current: AppStage) {
        withAnimation(.easeInOut(duration: 0.35)) {
            stage = nextStage(after: current)
        }
    }

    /// Skips any step the user has already done; the paywall only when they
    /// already have access.
    private func nextStage(after current: AppStage) -> AppStage {
        let order: [AppStage] = [.splash, .onboarding, .aiConsent, .keyboardGuide, .paywall, .main]
        let start = (order.firstIndex(of: current) ?? 0) + 1
        for candidate in order[start...] {
            switch candidate {
            case .onboarding where didCompleteOnboarding: continue
            case .aiConsent where AppSettingsStore.shared.aiConsent != .unknown: continue
            case .keyboardGuide where didSeeKeyboardGuide: continue
            case .paywall where subscriptions.hasAccess: continue
            default: return candidate
            }
        }
        return .main
    }
}

struct MainTabView: View {
    @ObservedObject private var consent = AIConsentCenter.shared
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @State private var showsOwnKeySetup = false

    var body: some View {
        TabView {
            AIWriterView()
                .tabItem { Label("Write", systemImage: "square.and.pencil") }

            EditingView()
                .tabItem { Label("Tools", systemImage: "wand.and.stars") }

            HumanizationView()
                .tabItem { Label("Humanize", systemImage: "person.wave.2") }

            SettingsView(showsDone: false)
                .tabItem { Label("Settings", systemImage: "gearshape") }
        }
        .tint(Theme.accent)
        .preferredColorScheme(.light)
        .sheet(isPresented: $consent.isPresentingPrompt) {
            AIConsentView(context: .prompt)
        }
        // Own Key plan with no key yet: help them add one first.
        .sheet(isPresented: $showsOwnKeySetup) {
            NavigationStack {
                OwnKeyView()
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showsOwnKeySetup = false }
                        }
                    }
            }
        }
        .task { checkOwnKeySetup() }
        .onChange(of: subscriptions.plan) { _, _ in checkOwnKeySetup() }
    }

    private func checkOwnKeySetup() {
        if subscriptions.hasOwnKeyPlan && OwnKeyRouting.activeProvider() == nil {
            showsOwnKeySetup = true
        }
    }
}

#Preview {
    RootView()
}
