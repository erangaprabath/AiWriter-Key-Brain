//
//  ProfileViewModel.swift
//  AiWriter — Features/Profile
//
//  The profile at the top of Settings: greeting, name, plan, writing score, requests
//  that worked and tokens. All counted on this iPhone (WritingStatsStore).
//

import Foundation
import Combine

// MARK: - Models

struct Profile: Equatable {
    /// "Good morning", by the time of day.
    let greeting: String
    let name: String?
    let stats: WritingStats
    let tokensThisMonth: Int
}

// MARK: - State Enums

enum ProfileState {
    case loading
    case data(Profile)
    case failure(Error)
}

// MARK: - ViewState

struct ProfileViewState {
    var profile: ProfileState = .loading
}

// MARK: - ViewModel

@MainActor
final class ProfileViewModel: ObservableObject {

    @Published var viewState = ProfileViewState()

    func load() {
        #if DEBUG
        // Design checks: KB_PROFILE_DEMO=1 shows sample numbers, saves nothing.
        if ProcessInfo.processInfo.environment["KB_PROFILE_DEMO"] != nil {
            let checks = (0..<20).map { GrammarCheck(words: 50, right: $0 < 10 ? 39 : 42) }
            viewState.profile = .data(Profile(greeting: Self.greeting, name: "Sam",
                                              stats: WritingStats(since: Date(timeIntervalSinceNow: -40 * 86_400),
                                                                  requests: 128, checks: checks),
                                              tokensThisMonth: 48_200))
            return
        }
        #endif
        viewState.profile = .data(Profile(greeting: Self.greeting,
                                          name: AppSettingsStore.shared.userProfile.firstName,
                                          stats: WritingStatsStore.load(),
                                          tokensThisMonth: WritingStatsStore.tokensThisMonth()))
    }

    private static var greeting: String {
        let text: String
        switch Calendar.current.component(.hour, from: Date()) {
        case 5..<12:  text = String(localized: "Good morning")
        case 12..<17: text = String(localized: "Good afternoon")
        default:      text = String(localized: "Good evening")
        }
        // "Good Evening" in English. Other languages keep their own rules
        // (Spanish writes "Buenas noches"; Japanese has no capitals).
        return AppLanguage.code == "en" ? text.capitalized(with: AppLanguage.locale) : text
    }

    func rename(_ name: String) {
        var profile = AppSettingsStore.shared.userProfile
        profile.name = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(40))
        AppSettingsStore.shared.userProfile = profile
        load()
    }
}
