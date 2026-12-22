//
//  SupportReport.swift
//  AiWriter — Services
//
//  The email "Contact support" opens: the user writes what happened, and the
//  details we'd otherwise have to ask for are filled in below it. App
//  version, iOS, device, plan, keyboard setup, AI engine and the last error.
//  Never the user's text or keys. The user sees all of it before sending.
//

import UIKit

@MainActor
enum SupportReport {

    static var subject: String {
        String(localized: "Key Brain support (\(appVersion))",
               comment: "Subject of the support email; the argument is the app version")
    }

    /// Subject when the address is tapped on the paywall.
    static var billingSubject: String {
        String(localized: "Key Brain billing question (\(appVersion))",
               comment: "Subject of an email to support sent from the paywall; the argument is the app version")
    }

    static var body: String {
        """


        ---
        \(String(localized: "Please write above this line. The details below help us fix it faster.", comment: "Line in the support email, above the app details"))

        \(details)
        """
    }

    /// The details block on its own (also copied when there's no mail app).
    static var details: String {
        let keyboard = KeyboardSetup.currentStatus()
        var lines = [
            "App: \(appVersion)",
            "iOS: \(UIDevice.current.systemVersion)",
            "Device: \(deviceModel)",
            "Plan: \(planText)",
            "AI engine: \(OwnKeyRouting.activeProvider()?.shortName ?? "Key Brain AI")",
            "AI processing allowed: \(AppSettingsStore.shared.aiConsent == .granted ? "yes" : "no")",
            "Keyboard added: \(keyboard.isAdded ? "yes" : "no")",
            "Full Access: \(keyboard.hasFullAccess ? "yes" : "no")",
            "App language: \(AppLanguage.code)",
            "English spelling: \(AppSettingsStore.shared.englishSpelling.rawValue)",
        ]
        if let error = LastErrorLog.last {
            let when = error.date.formatted(.iso8601)
            lines.append("Last error: \(when) · \(error.place) · \(error.tool) · \(error.code)")
            lines.append("  \(error.message)")
        } else {
            lines.append("Last error: none")
        }
        // Crashes, hangs and memory problems iOS reported (MetricKit).
        let problems = DiagnosticsLog.recent.prefix(5)
        if problems.isEmpty {
            lines.append("Crashes and memory problems: none reported")
        } else {
            lines.append("Crashes and memory problems:")
            for event in problems {
                lines.append("  \(event.date.formatted(.iso8601)) · \(event.place) · \(event.summary)")
            }
        }
        if let used = MemoryFootprint.currentMB { lines.append("App memory now: \(used) MB") }
        return lines.joined(separator: "\n")
    }

    static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }

    private static var planText: String {
        let subscriptions = SubscriptionManager.shared
        let plan: String
        if TestBuild.isActive { plan = "Test build" }
        else if subscriptions.isPro { plan = "Pro" }
        else if subscriptions.hasOwnKeyPlan { plan = "Own Key" }
        else { plan = "Free" }
        guard let trialEnd = subscriptions.trialEndDate else { return plan }
        return "\(plan), trial ends \(trialEnd.formatted(date: .abbreviated, time: .omitted))"
    }

    /// "iPhone17,1" (the hardware model; the simulator reports its host's).
    private static var deviceModel: String {
        if let simulated = ProcessInfo.processInfo.environment["SIMULATOR_MODEL_IDENTIFIER"] {
            return "\(simulated) (Simulator)"
        }
        var info = utsname()
        uname(&info)
        return withUnsafeBytes(of: &info.machine) { raw in
            String(decoding: raw.prefix { $0 != 0 }, as: UTF8.self)
        }
    }

    /// A mailto: link for when Mail isn't set up (opens the default mail app).
    static var mailtoURL: URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = AppLinks.supportEmail
        components.queryItems = [URLQueryItem(name: "subject", value: subject),
                                 URLQueryItem(name: "body", value: body)]
        return components.url
    }
}
