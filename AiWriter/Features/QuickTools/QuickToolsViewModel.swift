//
//  QuickToolsViewModel.swift
//  AiWriter — Features/QuickTools
//
//  Pick up to three tools for the keyboard's one-tap strip (Settings ›
//  Keyboard › Quick tools; the same picker is a step in onboarding).
//

import Foundation
import Combine

// MARK: - Models

struct QuickToolsSelection: Equatable {
    /// In strip order.
    let chosen: [QuickTool]
    /// Still the default (To English, their tone, Grammar).
    let isDefault: Bool
    /// The last tap was refused: already three, or it was the only one left.
    let limitReached: Bool
}

// MARK: - State Enums

enum QuickToolsSelectionState {
    case loading
    case data(QuickToolsSelection)
    case failure(Error)
}

// MARK: - ViewState

struct QuickToolsViewState {
    var selection: QuickToolsSelectionState = .loading
}

// MARK: - ViewModel

@MainActor
final class QuickToolsViewModel: ObservableObject {

    @Published var viewState = QuickToolsViewState()

    private let settings = AppSettingsStore.shared

    func load() {
        show(settings.userProfile, limitReached: false)
    }

    func toggle(_ tool: QuickTool) {
        var profile = settings.userProfile
        let changed = profile.toggleQuickTool(tool)
        if changed { settings.userProfile = profile }
        show(profile, limitReached: !changed)
    }

    func reset() {
        var profile = settings.userProfile
        profile.resetQuickTools()
        settings.userProfile = profile
        show(profile, limitReached: false)
    }

    private func show(_ profile: UserProfile, limitReached: Bool) {
        viewState.selection = .data(QuickToolsSelection(
            chosen: profile.keyboardQuickTools,
            isDefault: !profile.hasCustomQuickTools,
            limitReached: limitReached
        ))
    }
}
