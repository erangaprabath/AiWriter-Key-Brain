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
    /// The same address as the website's support, privacy and terms pages.
    static let supportEmail = "eranga87prabath@gmail.com"
    /// An email to support with a subject that says what it's about (no app
    /// details in the body; Contact support / SupportReport adds those).
    static func supportMailto(subject: String) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = supportEmail
        components.queryItems = [URLQueryItem(name: "subject", value: subject)]
        return components.url
    }

    static let manageSubscriptions = URL(string: "https://apps.apple.com/account/subscriptions")!

    /// Apple's page for asking for a refund (Apple decides refunds, not us).
    static let requestRefund = URL(string: "https://reportaproblem.apple.com")!
}
