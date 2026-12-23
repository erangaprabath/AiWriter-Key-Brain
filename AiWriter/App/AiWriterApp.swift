//
//  AiWriterApp.swift
//  AiWriter
//
//  Created by eranga Prabath on 2026-07-27.
//

import SwiftUI

@main
struct AiWriterApp: App {

    @Environment(\.scenePhase) private var scenePhase

    init() {
        // First, so every string below is in the language picked for KIVO.
        AppLanguage.startInApp()
        #if DEBUG
        // Design checks: KB_APP_LANGUAGE=ja switches the running app, as the picker does.
        if let code = ProcessInfo.processInfo.environment["KB_APP_LANGUAGE"] {
            AppLanguage.choose(code == "system" ? nil : code)
        }
        #endif
        TestBuild.replayFirstLaunchOnce()
        SubscriptionManager.shared.configure()
        // Crash, hang and memory reports from iOS, for "Contact support".
        MetricsReporter.start()
    }

    var body: some Scene {
        WindowGroup {
            #if DEBUG
            if let scene = ProcessInfo.processInfo.environment["KB_CAPTURE"] {
                MarketingCaptureView(scene: scene)
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "ownkey" {
                NavigationStack { OwnKeyView(provider: .gemini) }
                    .onAppear {
                        // KB_SEED_USAGE=1 adds sample token usage for the screenshot.
                        if ProcessInfo.processInfo.environment["KB_SEED_USAGE"] != nil {
                            for back in 0..<7 {
                                let day = Date().addingTimeInterval(-86400 * Double(back))
                                for _ in 0..<(3 + back * 2 % 7) { OwnKeyUsageStore.record(.gemini, input: 420, output: 160, on: day) }
                            }
                        }
                    }
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "keysetup" {
                OwnKeySetupView(onFinish: {})
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "newproject" {
                NewProjectGuideView()
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "keyboardguide" {
                KeyboardGuideView(onFinish: {})
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "paywall" {
                PaywallView(isIntro: true, onUnlocked: {})
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "usage" {
                let summary = OwnKeyUsageStore.summary(for: .gemini)
                let week = OwnKeyUsageStore.daily(for: .gemini).map { OwnKeyUsageDay(date: $0.date, usage: $0.usage) }
                OwnKeyUsageSectionView(state: .data(OwnKeyUsageSummary(provider: .gemini, today: summary.today,
                                                                       month: summary.month, week: week)),
                                       onOpenProvider: {})
                    .padding(20)
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "footer" {
                VStack(spacing: 40) {
                    MadeInSriLankaFooter()
                }
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "welcome" {
                WelcomeView(onContinue: {}, onSkip: {})
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "keyboard" {
                KeyboardSettingsView()
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "quicktools" {
                KeyboardToolsView()
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "tools" {
                EditingView()
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "settings" {
                // Design checks: KB_SCREEN=settings opens Settings as in the tab bar.
                SettingsView(showsDone: false)
            } else if ProcessInfo.processInfo.environment["KB_GRAMMAR_EVAL"] != nil {
                // The grammar regression set (Scripts/grammar_eval/run.sh).
                GrammarEvalView()
            } else if ProcessInfo.processInfo.environment["KB_AUTOCORRECT_TEST"] != nil {
                // Prints AUTOCORRECT lines to the console (see AutocorrectCheck).
                Text(verbatim: "Autocorrect check: see the console").onAppear { AutocorrectCheck.run() }
            } else if ProcessInfo.processInfo.environment["KB_SUGGESTION_BENCH"] != nil {
                // Prints BENCH lines to the console (see SuggestionBenchmark).
                Text(verbatim: "Suggestion benchmark: see the console").onAppear { SuggestionBenchmark.run() }
            } else if let probe = ProcessInfo.processInfo.environment["KB_KEYBOARD_PROBE"] {
                KeyboardProbeView(dark: probe == "dark")
            } else {
                root
            }
            #else
            root
            #endif
        }
    }

    private var root: some View {
        RootView()
            // Pick up a moved AI server without an App Store update.
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .active { RemoteConfigStore.shared.refreshIfStale() }
                // Leaving the app: the draft is saved now, not after the usual short wait.
                if phase == .background { WorkspaceStore.shared.save() }
            }
    }
}
