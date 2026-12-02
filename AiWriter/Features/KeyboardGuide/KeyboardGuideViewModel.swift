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
