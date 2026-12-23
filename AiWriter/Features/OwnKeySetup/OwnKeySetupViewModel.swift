//
//  OwnKeySetupViewModel.swift
//  AiWriter — Features/OwnKeySetup
//
//  The guide after buying the Own Key plan: what a key is, making one at
//  Google, pasting it, done. One thing per screen. Checking and saving is the
//  same code as Settings ▸ Your own AI key (OwnKeyViewModel).
//

import Foundation
import Combine

// MARK: - Models

enum OwnKeySetupStep: Int, CaseIterable, Identifiable {
    case intro, create, paste, done
    var id: Int { rawValue }
}

struct OwnKeySetupPoint: Identifiable {
    let id: String
    let icon: String
    let title: String
    let detail: String

    static func all(needsPaidKey: Bool) -> [OwnKeySetupPoint] {
        var points = [
            OwnKeySetupPoint(id: "what", icon: "key.fill",
                             title: String(localized: "What is a key?", comment: "Own Key guide: about AI keys"),
                             detail: String(localized: "A long password that lets KIVO use Gemini, Google's AI, for you.",
                                            comment: "Own Key guide: what an API key is")),
            needsPaidKey
                ? OwnKeySetupPoint(id: "price", icon: "creditcard.fill",
                                   title: String(localized: "Turn on billing at Google", comment: "Own Key guide, shown in Europe and the UK"),
                                   detail: String(localized: "In your region, Google asks for a key with billing turned on. Google charges you for what you use.",
                                                  comment: "Own Key guide, shown in Europe and the UK"))
                : OwnKeySetupPoint(id: "price", icon: "gift.fill",
                                   title: String(localized: "It's free from Google", comment: "Own Key guide: a Gemini key costs nothing"),
                                   detail: String(localized: "You don't need a card. Google limits how much you can use each day.",
                                                  comment: "Own Key guide: the free Gemini key")),
            OwnKeySetupPoint(id: "storage", icon: "lock.shield.fill",
                             title: String(localized: "Kept on this device"),
                             detail: String(localized: "Your key is saved in the iOS Keychain and sent only to \(AIProvider.gemini.company). We never see it.",
                                            comment: "Argument is the AI company: Google or OpenAI"))
        ]
        if !needsPaidKey {
            // Third, so it shows without scrolling on small iPhones.
            points.insert(OwnKeySetupPoint(
                id: "privacy", icon: "eye.fill",
                title: String(localized: "Leave out private details", comment: "Own Key guide: privacy of the free Gemini key"),
                detail: String(localized: "With a free key, Google can use your text to improve its products, and people may read it. You must be 18 or over.",
                               comment: "Own Key guide: Google's terms for free Gemini keys")), at: 2)
        }
        return points
    }
}

/// Google's terms: apps used in the EEA, Switzerland and the UK may only use
/// paid Gemini keys (ai.google.dev/gemini-api/terms).
enum GeminiKeyRules {
    private static let paidOnly: Set<String> = [
        "AT", "BE", "BG", "HR", "CY", "CZ", "DK", "EE", "FI", "FR", "DE", "GR", "HU", "IE", "IT", "LV", "LT", "LU",
        "MT", "NL", "PL", "PT", "RO", "SK", "SI", "ES", "SE", "IS", "LI", "NO", "CH", "GB"
    ]

    static var needsPaidKey: Bool {
        #if DEBUG
        if ProcessInfo.processInfo.environment["KB_EUROPE"] != nil { return true }
        #endif
        return paidOnly.contains(Locale.current.region?.identifier ?? "")
    }
}

// MARK: - ViewState

struct OwnKeySetupViewState {
    var step: OwnKeySetupStep = .intro
    /// The key check: loading = checking, failure = what went wrong.
    var save: OwnKeySaveState = .data(.idle)
    var draftKey: String = ""
    var isKeyVisible = false
    var canSubmit = false
    /// Google AI Studio is open inside the app.
    var showsKeyPage = false
    /// "Use a ChatGPT key instead" is open.
    var showsOtherKeys = false
    var asksToLeave = false
    /// The provider whose key was saved, for the last screen.
    var savedProvider: AIProvider = .gemini
    /// Saved, but the test request failed (credit, limits…).
    var warning: String?
    let needsPaidKey = GeminiKeyRules.needsPaidKey

    var points: [OwnKeySetupPoint] { OwnKeySetupPoint.all(needsPaidKey: needsPaidKey) }
    /// Everything that happens at Google; pasting has its own screen.
    var googleSteps: [OwnKeyStep] {
        let guide = Array(OwnKeyStep.freeGeminiGuide.prefix(4))
        guard needsPaidKey else { return guide }
        return [
            OwnKeyStep(id: 1, title: guide[0].title,
                       detail: String(localized: "Sign in with your Google account, the one you use for Gmail or YouTube.")),
            guide[1], guide[2],
            OwnKeyStep(id: 4, title: String(localized: "Turn on billing at Google", comment: "Own Key guide, shown in Europe and the UK"),
                       detail: String(localized: "Tap Set up billing under your key and add a way to pay.",
                                      comment: "Own Key guide, shown in Europe and the UK; project is Google AI Studio's word")),
            OwnKeyStep(id: 5, title: guide[3].title, detail: guide[3].detail)
        ]
    }

    var isChecking: Bool {
        if case .loading = save { return true }
        return false
    }

    var hasError: Bool {
        if case .failure = save { return true }
        return false
    }
}

// MARK: - ViewModel

@MainActor
final class OwnKeySetupViewModel: ObservableObject {

    @Published var viewState = OwnKeySetupViewState()

    private let keys: OwnKeyViewModel
    private let onFinish: () -> Void
    private var cancellable: AnyCancellable?

    init(keys: OwnKeyViewModel? = nil, onFinish: @escaping () -> Void) {
        self.keys = keys ?? OwnKeyViewModel(startProvider: .gemini)
        self.onFinish = onFinish
        #if DEBUG
        // Design checks: KB_KEY_STEP=0…3 opens a step.
        if let raw = ProcessInfo.processInfo.environment["KB_KEY_STEP"].flatMap(Int.init),
           let step = OwnKeySetupStep(rawValue: raw) { viewState.step = step }
        #endif
        cancellable = self.keys.$viewState.sink { [weak self] in self?.follow($0) }
    }

    /// Mirrors the key form, and moves on once the key is saved.
    private func follow(_ state: OwnKeyViewState) {
        viewState.save = state.save
        viewState.draftKey = state.draftKey
        viewState.isKeyVisible = state.isKeyVisible
        viewState.canSubmit = state.canSubmit
        guard case .data(let result) = state.save else { return }
        switch result {
        case .idle: break
        case .saved(let provider): finishStep(provider, warning: nil)
        case .savedWithWarning(let provider, let message): finishStep(provider, warning: message)
        }
    }

    private func finishStep(_ provider: AIProvider, warning: String?) {
        viewState.savedProvider = provider
        viewState.warning = warning
        viewState.step = .done
    }

    // MARK: - Steps

    func go(to step: OwnKeySetupStep) { viewState.step = step }

    func back() {
        guard !viewState.isChecking, let previous = OwnKeySetupStep(rawValue: viewState.step.rawValue - 1) else { return }
        viewState.step = previous
    }

    func openKeyPage() { viewState.showsKeyPage = true }

    /// Back from Google: the next thing to do is paste.
    func keyPageClosed() {
        viewState.showsKeyPage = false
        viewState.step = .paste
    }

    // MARK: - Key

    /// Checks a pasted key straight away.
    func paste(_ text: String) { keys.pasteFromKeyPage(text) }
    func updateDraft(_ text: String) { keys.updateDraft(text) }
    func toggleKeyVisibility() { keys.toggleKeyVisibility() }
    func submit() { keys.submit() }

    /// Closed the full key screen: done if a key was added there.
    func otherKeysClosed() {
        if let provider = OwnKeyRouting.activeProvider() { finishStep(provider, warning: nil) }
    }

    // MARK: - Leaving

    func askToLeave() { viewState.asksToLeave = true }
    func finish() { onFinish() }
}
