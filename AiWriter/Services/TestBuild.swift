//
//  TestBuild.swift
//  AiWriter — Services
//
//  Only the App Store build shows the subscription. Every other build (run
//  from Xcode on the simulator or a phone, or shared through Diawi) unlocks
//  everything and never shows the paywall, upgrade card or plan prices.
//
//  How it's detected: App Store builds (and TestFlight, which is the same
//  build Apple reviews) carry no provisioning profile; Xcode and Ad Hoc
//  builds always do, and the simulator counts as Xcode.
//
//  To see the real paywall from Xcode, run with KB_SHOW_SUBSCRIPTIONS=1.
//

import Foundation

enum TestBuild {

    static let isActive: Bool = {
        #if DEBUG
        if ProcessInfo.processInfo.environment["KB_SHOW_SUBSCRIPTIONS"] != nil { return false }
        #endif
        #if targetEnvironment(simulator)
        return true
        #else
        return Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision") != nil
        #endif
    }()
}
