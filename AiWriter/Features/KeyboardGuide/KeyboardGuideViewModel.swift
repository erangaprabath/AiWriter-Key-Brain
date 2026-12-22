//
//  KeyboardGuideViewModel.swift
//  AiWriter — Features/KeyboardGuide
//
//  Step-by-step guide for adding the Key Brain keyboard, with live status
//  that refreshes when the user comes back from the Settings app.
//

import Foundation
import Combine
import UIKit

// MARK: - Models

struct KeyboardSetupStatus: Equatable {
    let isAdded: Bool
    let hasFullAccess: Bool

    var isComplete: Bool { isAdded && hasFullAccess }
}

struct KeyboardGuideStep: Identifiable, Equatable {
    let id: Int
    let symbol: String
    let title: String
    let detail: String
}

struct KeyboardGuideContent: Equatable {
    let steps: [KeyboardGuideStep]
    let tips: [KeyboardGuideStep]
    /// What Full Access is used for, and what is never collected. In step with
    /// the privacy policy (Website/privacy, "The Key Brain keyboard").
    var fullAccessUses: [KeyboardGuideStep] = KeyboardGuideContent.standardFullAccessUses
    var neverCollected: [KeyboardGuideStep] = KeyboardGuideContent.standardNeverCollected

    static let standardFullAccessUses = [
        KeyboardGuideStep(id: 201, symbol: "sparkles", title: String(localized: "Reaching the AI", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "When you tap a tool, the text before the cursor is sent to be rewritten, to Key Brain AI or to your own Gemini or ChatGPT key.")),
        KeyboardGuideStep(id: 202, symbol: "doc.on.clipboard", title: String(localized: "A message you copied", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "Read only when you tap Reply, Simplify or Translate, to work on that message.")),
        KeyboardGuideStep(id: 203, symbol: "arrow.left.arrow.right", title: String(localized: "Your settings", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "The app and the keyboard share your settings, like your language and theme.")),
    ]

    static let standardNeverCollected = [
        KeyboardGuideStep(id: 301, symbol: "keyboard", title: String(localized: "What you type", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Not recorded and not sent. Nothing leaves your iPhone until you tap a tool.")),
        KeyboardGuideStep(id: 302, symbol: "lock", title: String(localized: "Passwords", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "iOS always switches to Apple's keyboard in password fields, so Key Brain never sees them.")),
        KeyboardGuideStep(id: 305, symbol: "creditcard", title: String(localized: "Card and bank details", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Card numbers, IBANs, account numbers, CVVs and one-time codes are swapped out on your iPhone before anything goes to the AI, then put back in the result.")),
        KeyboardGuideStep(id: 303, symbol: "eye.slash", title: String(localized: "Ads and tracking", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "None. Key Brain doesn't store your text or use it to train AI.")),
        KeyboardGuideStep(id: 304, symbol: "iphone", title: String(localized: "Words it learns", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Stay on this iPhone. You can clear them in Settings.")),
    ]

    static let standard = KeyboardGuideContent(
        steps: [
            KeyboardGuideStep(id: 1, symbol: "gear", title: String(localized: "Open Settings"),
                              detail: String(localized: "Tap the button below — it opens Key Brain's page in the Settings app.")),
            KeyboardGuideStep(id: 2, symbol: "keyboard", title: String(localized: "Tap “Keyboards”", comment: "Setup step. “Keyboards” is the iOS Settings row name; use the name iOS shows in this language"),
                              detail: String(localized: "It's near the top of the Key Brain settings page.")),
            KeyboardGuideStep(id: 3, symbol: "switch.2", title: String(localized: "Turn on Key Brain"),
                              detail: String(localized: "Flip the Key Brain switch on to add it to your keyboards.")),
            KeyboardGuideStep(id: 4, symbol: "lock.open", title: String(localized: "Allow Full Access"),
                              detail: String(localized: "Turn on Allow Full Access so the keyboard can reach the AI. Your text is only sent when you tap a tool.", comment: "“Allow Full Access” is the iOS switch name; use the name iOS shows in this language")),
            KeyboardGuideStep(id: 5, symbol: "globe", title: String(localized: "Switch to Key Brain"),
                              detail: String(localized: "In any app, tap and hold the 🌐 globe key and pick Key Brain."))
        ],
        tips: [
            KeyboardGuideStep(id: 101, symbol: "arrow.triangle.branch", title: String(localized: "Another way in", comment: "Tip title: a second route to add the keyboard"),
                              detail: String(localized: "Settings ▸ General ▸ Keyboard ▸ Keyboards ▸ Add New Keyboard ▸ Key Brain.", comment: "iOS Settings path; use the menu names iOS shows in this language. Keep “Key Brain” as is.")),
            KeyboardGuideStep(id: 102, symbol: "hand.tap", title: String(localized: "Quick switch", comment: "Tip title: switching between keyboards"),
                              detail: String(localized: "Tap the 🌐 globe key once to cycle keyboards, or hold it to choose.")),
            KeyboardGuideStep(id: 103, symbol: "lock.shield", title: String(localized: "Secure fields", comment: "Tip title: password and phone-number fields"),
                              detail: String(localized: "iOS always uses the system keyboard for passwords and phone numbers — that's expected."))
        ]
    )
}

// MARK: - State Enums

enum KeyboardSetupStatusState {
    case loading
    case data(KeyboardSetupStatus)
    case failure(Error)
}

// MARK: - ViewState

struct KeyboardGuideViewState {
    var status: KeyboardSetupStatusState = .loading
    let content: KeyboardGuideContent = .standard
}

// MARK: - ViewModel

@MainActor
final class KeyboardGuideViewModel: ObservableObject {

    @Published var viewState = KeyboardGuideViewState()

    func load() async {
        show(KeyboardSetup.currentStatus())
    }

    /// Re-checks every second while the guide is open. Full Access can only be
    /// confirmed by the keyboard itself (it saves it each time it opens), so
    /// this turns green the moment the user switches to Key Brain.
    func watch() async {
        while !Task.isCancelled {
            let status = KeyboardSetup.currentStatus()
            show(status)
            if status.isComplete { return }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func show(_ status: KeyboardSetupStatus) {
        if case .data(let current) = viewState.status, current == status { return }
        viewState.status = .data(status)
    }

    func openSettings() {
        KeyboardSetup.openSystemSettings()
    }
}
