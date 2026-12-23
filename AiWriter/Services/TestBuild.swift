//
//  TestBuild.swift
//  AiWriter — Services
//
//  Builds shared with testers (Diawi) show the subscription like the App Store
//  build: paywall, plans and buying. Their purchases go to Apple's sandbox, so
//  nothing is charged; the tester signs in with a Sandbox Apple Account in
//  Settings › Developer on the iPhone.
//
//  To unlock everything instead, with no paywall or prices:
//  - running from Xcode: set KB_UNLOCK_ALL=1
//  - a build to share: add the UNLOCK_ALL compile condition on the xcodebuild
//    command line (never in the project).
//

import Foundation

enum TestBuild {

    /// Everything is unlocked, and the paywall and plan prices are hidden.
    static let isActive: Bool = {
        #if UNLOCK_ALL
        return true
        #elseif DEBUG
        return ProcessInfo.processInfo.environment["KB_UNLOCK_ALL"] != nil
        #else
        return false
        #endif
    }()

    /// Shared outside the App Store. App Store builds (and TestFlight, which is
    /// the same build Apple reviews) carry no provisioning profile.
    private static var isShared: Bool {
        #if DEBUG
        return false
        #else
        return Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") != nil
        #endif
    }

    /// Replays the first launch once in a shared build, so the intro leads to
    /// the paywall on a phone that already had the app. Text, keys and settings
    /// stay. Never runs in the App Store build.
    static func replayFirstLaunchOnce() {
        let defaults = UserDefaults.standard
        guard isShared, !isActive, !defaults.bool(forKey: "paywallTestReplayed") else { return }
        defaults.set(true, forKey: "paywallTestReplayed")
        defaults.set(false, forKey: "didCompleteOnboarding")
        // Earlier tester builds saved "Pro" here; RevenueCat sets the real plan.
        AppSettingsStore.shared.isPro = false
        AppSettingsStore.shared.hasOwnKeyPlan = false
    }
}
