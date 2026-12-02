//
//  AIConsentViewModel.swift
//  AiWriter — Features/AIConsent
//
//  "Allow AI processing?" — explains what is sent to the external AI service
//  and records the user's choice. All wording lives here so it can be kept in
//  line with the privacy policy.
//

import Foundation
import Combine

// MARK: - Models

struct AIConsentPoint: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String

    static let all: [AIConsentPoint] = [
        AIConsentPoint(
            id: "on-tap", icon: "hand.tap",
            title: String(localized: "Only when you tap a tool"),
            detail: String(localized: "The text you're rewriting is sent to an external AI service only when you tap a tool. Typing alone never leaves your device.")
        ),
        AIConsentPoint(
            id: "not-stored", icon: "lock.shield",
            title: String(localized: "Not stored, not used for training"),
            detail: String(localized: "Your text is used only to create your result. It isn't stored and isn't used to train AI models.")
        ),
        AIConsentPoint(
            id: "your-choice", icon: "switch.2",
            title: String(localized: "Your choice"),
            detail: String(localized: "You can change this anytime in Settings. Without it, AI tools that need the service stay off.")
        )
    ]
}

/// Where the consent screen is shown — changes the buttons.
enum AIConsentContext {
    /// First-launch step.
    case onboarding
    /// Just-in-time, when a tool needs the AI service.
    case prompt
    /// From Settings, to review or change the choice.
    case settings
}

// MARK: - ViewState

struct AIConsentViewState {
    let points: [AIConsentPoint] = AIConsentPoint.all
    var status: AIConsent = .unknown
    var context: AIConsentContext = .prompt

    var primaryTitle: String {
        context == .settings && status == .granted
            ? String(localized: "Keep allowed", comment: "Button: keep allowing AI processing")
            : String(localized: "Allow", comment: "Button: allow AI processing")
    }

    var secondaryTitle: String {
        if context == .settings && status == .granted { return String(localized: "Turn off AI processing") }
        return String(localized: "Not now", comment: "Button: decline AI processing for now")
    }

    var isSecondaryDestructive: Bool { context == .settings && status == .granted }
}

// MARK: - ViewModel

@MainActor
final class AIConsentViewModel: ObservableObject {

    @Published var viewState = AIConsentViewState()

    private let center: AIConsentCenter

    init(context: AIConsentContext, center: AIConsentCenter? = nil) {
        self.center = center ?? .shared
        viewState.context = context
        viewState.status = self.center.status
    }

    func allow() {
        center.set(.granted)
        viewState.status = .granted
    }

    func decline() {
        center.set(.declined)
        viewState.status = .declined
    }
}
