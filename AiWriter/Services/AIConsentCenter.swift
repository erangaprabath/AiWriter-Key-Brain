//
//  AIConsentCenter.swift
//  AiWriter — Services
//
//  Asks for AI-processing consent just in time: when a tool needs the external
//  AI service and the user hasn't allowed it, the main screen shows the
//  consent sheet, and "I agree" re-runs the tool they tapped.
//

import Foundation
import Combine

@MainActor
final class AIConsentCenter: ObservableObject {

    static let shared = AIConsentCenter()

    @Published var isPresentingPrompt = false
    @Published private(set) var status: AIConsent = AppSettingsStore.shared.aiConsent

    private var pendingRetry: (() -> Void)?

    /// Shows the consent sheet; `retry` runs if the user allows.
    func request(retry: (() -> Void)? = nil) {
        pendingRetry = retry
        isPresentingPrompt = true
    }

    func set(_ consent: AIConsent) {
        AppSettingsStore.shared.aiConsent = consent
        status = consent
        isPresentingPrompt = false
        let retry = pendingRetry
        pendingRetry = nil
        if consent == .granted { retry?() }
    }
}
