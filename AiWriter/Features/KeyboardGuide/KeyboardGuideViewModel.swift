//
//  KeyboardGuideViewModel.swift
//  AiWriter — Features/KeyboardGuide
//
//  The two setup guides (add the keyboard, allow Full Access), with live
//  status that refreshes when the user comes back from the Settings app.
//

import Foundation
import Combine
import SwiftUI

// MARK: - Models

/// Full Access comes second: iOS only shows its switch once the keyboard is added.
enum KeyboardGuide: Int, CaseIterable, Identifiable {
    case addKeyboard = 1, fullAccess

    var id: Int { rawValue }
}

struct KeyboardSetupStatus: Equatable {
    let isAdded: Bool
    let hasFullAccess: Bool

    var isComplete: Bool { isAdded && hasFullAccess }

    func isDone(_ guide: KeyboardGuide) -> Bool {
        switch guide {
        case .addKeyboard: return isAdded
        case .fullAccess: return isComplete
        }
    }
}

struct KeyboardGuideStep: Identifiable, Equatable {
    let id: Int
    let symbol: String
    let title: String
    let detail: String
}

struct KeyboardGuideContent: Equatable {
    let addSteps: [KeyboardGuideStep]
    let fullAccessSteps: [KeyboardGuideStep]
    /// Another way to add the keyboard (guide 1).
    let addTips: [KeyboardGuideStep]
    /// Using it once it's set up (guide 2).
    let useTips: [KeyboardGuideStep]
    /// What Full Access is used for, and what is never collected. In step with
    /// the privacy policy (Website/privacy, "The KIVO keyboard").
    var fullAccessUses: [KeyboardGuideStep] = KeyboardGuideContent.standardFullAccessUses
    var neverCollected: [KeyboardGuideStep] = KeyboardGuideContent.standardNeverCollected

    static let standardFullAccessUses = [
        KeyboardGuideStep(id: 201, symbol: "sparkles", title: String(localized: "Reaching the AI", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "When you tap a tool, the text before the cursor is sent to be rewritten, to KIVO AI or to your own Gemini or ChatGPT key.")),
        KeyboardGuideStep(id: 202, symbol: "doc.on.clipboard", title: String(localized: "A message you copied", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "Read only when you tap Reply, Simplify or Translate, to work on that message.")),
        KeyboardGuideStep(id: 203, symbol: "arrow.left.arrow.right", title: String(localized: "Your settings", comment: "Full Access explainer: what it's used for"),
                          detail: String(localized: "The app and the keyboard share your settings, like your language and theme.")),
    ]

    static let standardNeverCollected = [
        KeyboardGuideStep(id: 301, symbol: "keyboard", title: String(localized: "What you type", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Not recorded and not sent. Nothing leaves your iPhone until you tap a tool.")),
        KeyboardGuideStep(id: 302, symbol: "lock", title: String(localized: "Passwords", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "iOS always switches to Apple's keyboard in password fields, so KIVO never sees them.")),
        KeyboardGuideStep(id: 305, symbol: "creditcard", title: String(localized: "Card and bank details", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Card numbers, IBANs, account numbers, CVVs and one-time codes are swapped out on your iPhone before anything goes to the AI, then put back in the result.")),
        KeyboardGuideStep(id: 303, symbol: "eye.slash", title: String(localized: "Ads and tracking", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "None. KIVO doesn't store your text or use it to train AI.")),
        KeyboardGuideStep(id: 304, symbol: "iphone", title: String(localized: "Words it learns", comment: "Full Access explainer: never collected"),
                          detail: String(localized: "Stay on this iPhone. You can clear them in the Keyboard tab.")),
    ]

    private static let openSettings = KeyboardGuideStep(
        id: 1, symbol: "gear", title: String(localized: "Open Settings"),
        detail: String(localized: "Tap the button below. If you land on the main Settings page, tap Apps, then KIVO.", comment: "Setup step detail. “Settings” and “Apps” are iOS names; use the names iOS shows in this language"))
    private static let tapKeyboards = KeyboardGuideStep(
        id: 2, symbol: "keyboard", title: String(localized: "Tap “Keyboards”", comment: "Setup step. “Keyboards” is the iOS Settings row name; use the name iOS shows in this language"),
        detail: String(localized: "It's near the top of the KIVO settings page."))

    static let standard = KeyboardGuideContent(
        addSteps: [
            openSettings,
            tapKeyboards,
            KeyboardGuideStep(id: 3, symbol: "switch.2", title: String(localized: "Turn on KIVO"),
                              detail: String(localized: "Flip the KIVO switch on to add it to your keyboards.")),
            KeyboardGuideStep(id: 4, symbol: "arrow.uturn.backward", title: String(localized: "Come back here", comment: "Keyboard setup step: return from iOS Settings to KIVO"),
                              detail: String(localized: "This page shows a check mark once the keyboard is added.")),
        ],
        fullAccessSteps: [
            openSettings,
            tapKeyboards,
            KeyboardGuideStep(id: 3, symbol: "lock.open", title: String(localized: "Turn on “Allow Full Access”", comment: "Setup step. “Allow Full Access” is the iOS switch name; use the name iOS shows in this language"),
                              detail: String(localized: "It's the switch under KIVO.", comment: "Setup step detail: where the Allow Full Access switch is")),
            KeyboardGuideStep(id: 4, symbol: "checkmark.shield", title: String(localized: "Tap “Allow”", comment: "Setup step. “Allow” is the button in iOS's Full Access question; use the name iOS shows in this language"),
                              detail: String(localized: "iOS shows the same warning for every keyboard. Below you can read what KIVO uses it for.")),
            KeyboardGuideStep(id: 5, symbol: "globe", title: String(localized: "Switch to KIVO"),
                              detail: String(localized: "In any app, tap and hold the 🌐 globe key and pick KIVO."))
        ],
        addTips: [
            KeyboardGuideStep(id: 101, symbol: "arrow.triangle.branch", title: String(localized: "Another way in", comment: "Tip title: a second route to add the keyboard"),
                              detail: String(localized: "Settings ▸ General ▸ Keyboard ▸ Keyboards ▸ Add New Keyboard ▸ KIVO.", comment: "iOS Settings path; use the menu names iOS shows in this language. Keep “KIVO” as is.")),
        ],
        useTips: [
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
    var guide: KeyboardGuide = .addKeyboard
    var status: KeyboardSetupStatusState = .loading
    /// Guide 2 was reached from guide 1.
    var canGoBack = false
    /// The box that confirms Full Access has the keyboard open.
    var isConfirming = false
    let content: KeyboardGuideContent = .standard

    /// The guide on screen is finished.
    var isGuideDone: Bool {
        if case .data(let status) = status { return status.isDone(guide) }
        return false
    }

    /// The button would sit on top of the confirm box while the keyboard is open.
    var showsControls: Bool { !isConfirming || isGuideDone }
}

// MARK: - ViewModel

@MainActor
final class KeyboardGuideViewModel: ObservableObject {

    @Published var viewState = KeyboardGuideViewState()

    /// Without a guide, the first one that isn't done. Full Access can't be
    /// allowed before the keyboard is added, so that guide waits for the first.
    init(guide: KeyboardGuide? = nil) {
        let status = KeyboardSetup.currentStatus()
        viewState.status = .data(status)
        viewState.guide = status.isAdded ? (guide ?? .fullAccess) : .addKeyboard
    }

    // MARK: - Pages

    func showFullAccess() {
        withAnimation(.easeInOut(duration: 0.25)) {
            viewState.guide = .fullAccess
            viewState.canGoBack = true
        }
    }

    func back() {
        withAnimation(.easeInOut(duration: 0.25)) {
            viewState.guide = .addKeyboard
            viewState.canGoBack = false
        }
    }

    // MARK: - Status

    func load() async {
        show(KeyboardSetup.currentStatus())
    }

    /// Re-checks every second while the guide is open. Full Access can only be
    /// confirmed by the keyboard itself (it saves it each time it opens), so
    /// this turns green the moment the user switches to KIVO.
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
