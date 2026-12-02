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
        // First, so every string below is in the language picked for Key Brain.
        AppLanguage.startInApp()
        #if DEBUG
        // Design checks: KB_APP_LANGUAGE=ja switches the running app, as the picker does.
        if let code = ProcessInfo.processInfo.environment["KB_APP_LANGUAGE"] {
            AppLanguage.choose(code == "system" ? nil : code)
        }
        #endif
        SubscriptionManager.shared.configure()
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
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "tools" {
                EditingView()
            } else if ProcessInfo.processInfo.environment["KB_SCREEN"] == "settings" {
                // Design checks: KB_SCREEN=settings opens Settings as in the tab bar.
                SettingsView(showsDone: false)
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
            }
    }
}
