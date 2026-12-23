//
//  WelcomeViewModel.swift
//  AiWriter — Features/Welcome
//
//  The first screen after the splash: a floating keyboard types a message the
//  way people type at home, and it turns into clear English. Nothing is sent
//  anywhere; it's the same example the onboarding uses.
//

import Foundation
import Combine

// MARK: - Models

struct WelcomeDemo: Equatable {
    enum Phase: Equatable { case typing, working, done }

    var phase = Phase.typing
    /// What's in the message field.
    var text = ""
    /// The key being pressed, e.g. "m" or " ".
    var pressedKey: Character?
    let typed: String
    let english: String

    var mood: KeyMood {
        switch phase {
        case .typing:  return .read
        case .working: return .work
        case .done:    return .done
        }
    }
}

// MARK: - State Enums

enum WelcomeDemoState {
    case loading
    case data(WelcomeDemo)
    case failure(Error)
}

// MARK: - ViewState

struct WelcomeViewState {
    var demo: WelcomeDemoState = .loading
}

// MARK: - ViewModel

@MainActor
final class WelcomeViewModel: ObservableObject {

    @Published var viewState = WelcomeViewState()

    /// Runs until the screen goes away. With Reduce Motion, just the result.
    func play(isStill: Bool) async {
        let typing = TypingLanguage.ordered(appLanguage: AppLanguage.code).first ?? .sinhala
        let sample = typing.sample
        var demo = WelcomeDemo(typed: sample.typed, english: sample.english)
        if isStill {
            demo.phase = .done
            demo.text = sample.english
            viewState.demo = .data(demo)
            return
        }
        while !Task.isCancelled {
            demo.phase = .typing
            demo.text = ""
            demo.pressedKey = nil
            viewState.demo = .data(demo)
            await pause(700)
            for character in sample.typed {
                if Task.isCancelled { return }
                demo.text.append(character)
                demo.pressedKey = character
                viewState.demo = .data(demo)
                await pause(75)
            }
            demo.pressedKey = nil
            viewState.demo = .data(demo)
            await pause(450)
            demo.phase = .working
            viewState.demo = .data(demo)
            await pause(1300)
            if Task.isCancelled { return }
            demo.phase = .done
            demo.text = sample.english
            viewState.demo = .data(demo)
            await pause(4200)
        }
    }

    private func pause(_ milliseconds: Int) async {
        try? await Task.sleep(for: .milliseconds(milliseconds))
    }
}
