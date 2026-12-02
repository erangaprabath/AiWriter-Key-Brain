//
//  AppLinks.swift
//  AiWriter — Services
//
//  External links shown on the paywall, the AI-consent screen and in Settings.
//  App Review requires working Terms and Privacy links on any screen that
//  sells a subscription.
//

import Foundation

enum AppLinks {
    /// The `Website/` folder, deployed on Vercel.
    static let website = URL(string: "https://key-brain.vercel.app")!

    static let termsOfUse = URL(string: "https://key-brain.vercel.app/terms")!
    static let privacyPolicy = URL(string: "https://key-brain.vercel.app/privacy")!
    static let support = URL(string: "https://key-brain.vercel.app/support")!

    static let manageSubscriptions = URL(string: "https://apps.apple.com/account/subscriptions")!
}
