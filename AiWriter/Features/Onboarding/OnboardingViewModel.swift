//
//  OnboardingViewModel.swift
//  AiWriter — Features/Onboarding
//
//  A short, personal setup on first launch (replayable from Settings):
//  app language → name → how they type → a hands-on try → what they write →
//  their tone → quick tools → keyboard look → a summary. Each answer shapes the next steps
//  and is saved (UserProfile) so the app and the keyboard can tailor
//  themselves.
//

import Foundation
import Combine

// MARK: - Steps

enum OnboardingStep: Int, CaseIterable, Identifiable {
    case language, name, typing, tryIt, translateTo, goals, tone, quickTools, aiKey, customize, ready

    var id: Int { rawValue }
}

// MARK: - Models

/// The "free Gemini key" step: why bring your own key (the lowest-price
/// plan) and how to get a free one in Google AI Studio.
struct OnboardingAIKey: Equatable {
    /// A key that's saved and in use (nil = none yet).
    var connected: AIProvider?
    /// The Own Key plan's price, e.g. "$0.99 per month" (nil: not loaded,
    /// not on sale, or a tester build).
    var planPrice: String?
    /// Prices and plans are shown (never in tester builds).
    let showsPlans: Bool

    var steps: [OwnKeyStep] { OwnKeyStep.freeGeminiGuide }
}

/// The hands-on demo: their own kind of message types itself out, then they
/// tap the tool and see it turn into English.
struct OnboardingDemo: Equatable {
    let input: String
    let output: String
    let tool: RefineMode
    var shownCharacters: Int = 0
    var isConverted = false

    init(profile: UserProfile) {
        let typing = profile.typing ?? .sinhala
        input = typing.sample.typed
        output = typing.sample.english
        tool = typing == .english ? .improve : .transliterate
    }

    var isTyping: Bool { shownCharacters < input.count }
    var visibleInput: String { String(input.prefix(shownCharacters)) }
}

/// One line on the "You're all set" card.
struct OnboardingSummaryItem: Identifiable, Equatable {
    let icon: String
    let label: String
    let value: String

    var id: String { icon }
}

// MARK: - State Enums

enum OnboardingLanguagesState {
    case loading
    case data([LanguageOption])
    case failure(Error)
}

enum OnboardingProfileState {
    case loading
    case data(UserProfile)
    case failure(Error)
}

enum OnboardingAIKeyState {
    case loading
    case data(OnboardingAIKey)
    case failure(Error)
}

enum OnboardingDemoState {
    /// Converting: the tool was tapped.
    case loading
    case data(OnboardingDemo)
    case failure(Error)
}

// MARK: - ViewState

struct OnboardingViewState {
    var step: OnboardingStep = .language
    var languages: OnboardingLanguagesState = .loading
    var profile: OnboardingProfileState = .loading
    var demo: OnboardingDemoState = .loading
    /// The last quick-tool tap was refused (already three, or the last one).
    var quickToolLimitReached = false
    var aiKey: OnboardingAIKeyState = .loading
    /// The AI keys screen is open over onboarding, on this provider's tab.
    var keySetupProvider: AIProvider? = nil

    let steps = OnboardingStep.allCases

    var isFirst: Bool { step == steps.first }
    var isLast: Bool { step == steps.last }
}

// MARK: - ViewModel

@MainActor
final class OnboardingViewModel: ObservableObject {

    @Published var viewState = OnboardingViewState()

    private let onComplete: () -> Void
    private let settings = AppSettingsStore.shared
    private var demoTask: Task<Void, Never>?

    init(onComplete: @escaping () -> Void) {
        self.onComplete = onComplete
        load()
    }

    deinit { demoTask?.cancel() }

    func load() {
        viewState.languages = .data(LanguageOption.all())
        var profile = settings.userProfile
        // The app's language leads: Sinhala → Singlish, Spanish → Spanish.
        if profile.typing == nil {
            profile.typing = TypingLanguage.allCases.first { $0 != .english && $0.languageCode == AppLanguage.code }
        }
        viewState.profile = .data(profile)
        viewState.demo = .data(OnboardingDemo(profile: profile))
        #if DEBUG
        // Screenshots and design checks: KB_ONBOARDING_STEP=3 opens "Try it".
        if let raw = ProcessInfo.processInfo.environment["KB_ONBOARDING_STEP"].flatMap(Int.init),
           let step = OnboardingStep(rawValue: raw) {
            goTo(step)
            if ProcessInfo.processInfo.environment["KB_ONBOARDING_RUN_DEMO"] != nil {
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(2.5))
                    self?.runDemo()
                }
            }
        }
        #endif
    }

    /// Typing choices, the app's own language first.
    var typingOptions: [TypingLanguage] { TypingLanguage.ordered(appLanguage: AppLanguage.code) }

    /// The answers so far.
    var profile: UserProfile {
        if case .data(let profile) = viewState.profile { return profile }
        return UserProfile()
    }

    // MARK: - Navigation

    func goTo(_ step: OnboardingStep) {
        guard step != viewState.step else { return }
        viewState.step = step
        if step == .tryIt { startDemo() }
        if step == .aiKey { Task { await loadAIKey() } }
    }

    // MARK: - Free Gemini key

    /// Whether a key is already in use, and the Own Key plan's price.
    func loadAIKey() async {
        let showsPlans = !TestBuild.isActive
        var aiKey = OnboardingAIKey(connected: OwnKeyRouting.activeProvider(), planPrice: nil, showsPlans: showsPlans)
        if case .data(let current) = viewState.aiKey { aiKey.planPrice = current.planPrice }
        viewState.aiKey = .data(aiKey)
        guard showsPlans, aiKey.planPrice == nil,
              let plan = try? await StoreOwnKeyPlanProvider().plan() else { return }
        aiKey.planPrice = String(localized: "\(plan.price) \(plan.period)",
                                 comment: "Own Key plan price and period, e.g. $0.99 per month")
        viewState.aiKey = .data(aiKey)
    }

    /// "Paste my key" (Gemini) or "Have a ChatGPT key instead?" (OpenAI).
    func openKeySetup(_ provider: AIProvider) {
        viewState.keySetupProvider = provider
    }

    /// The AI keys screen closed: show whether a key is now connected.
    func keySetupClosed() {
        viewState.keySetupProvider = nil
        Task { await loadAIKey() }
    }

    func advance() {
        guard let next = OnboardingStep(rawValue: viewState.step.rawValue + 1) else {
            finish()
            return
        }
        goTo(next)
    }

    func back() {
        guard let previous = OnboardingStep(rawValue: viewState.step.rawValue - 1) else { return }
        goTo(previous)
    }

    func skip() {
        finish()
    }

    private func finish() {
        demoTask?.cancel()
        var profile = self.profile
        // Keep the language the Translate step showed, even if it wasn't tapped.
        if profile.translateTo == nil { profile.translateTo = profile.translateLanguage.code }
        settings.userProfile = profile
        onComplete()
    }

    // MARK: - Answers

    /// Switches the app's language at once (the screen rebuilds in it).
    func chooseLanguage(_ option: LanguageOption) {
        // Their typing style is guessed again from the new language
        // (Japanese → Romaji, English → the Singlish demo) until they pick one.
        update { $0.typing = nil }
        AppLanguageCenter.shared.choose(option.code)
        viewState.languages = .data(LanguageOption.all())
    }

    func setName(_ name: String) {
        update { $0.name = String(name.prefix(30)) }
    }

    func chooseTyping(_ typing: TypingLanguage) {
        update { $0.typing = typing }
        viewState.demo = .data(OnboardingDemo(profile: profile))
    }

    func toggleGoal(_ goal: WritingGoal) {
        update { profile in
            if let index = profile.goals.firstIndex(of: goal) {
                profile.goals.remove(at: index)
            } else {
                profile.goals.append(goal)
            }
        }
    }

    /// The language copied messages are translated into.
    func chooseTranslate(_ language: Language) {
        update { $0.translateTo = language.code }
    }

    func chooseTone(_ tone: RefineMode) {
        update { $0.tone = tone }
    }

    /// Adds or removes a tool on the keyboard's quick strip (up to three).
    func toggleQuickTool(_ tool: QuickTool) {
        var changed = false
        update { changed = $0.toggleQuickTool(tool) }
        viewState.quickToolLimitReached = !changed
    }

    private func update(_ change: (inout UserProfile) -> Void) {
        var profile = self.profile
        change(&profile)
        viewState.profile = .data(profile)
        settings.userProfile = profile
    }

    // MARK: - Demo

    /// Types their sample out, letter by letter.
    func startDemo() {
        demoTask?.cancel()
        let demo = OnboardingDemo(profile: profile)
        viewState.demo = .data(demo)
        demoTask = Task { [weak self] in
            for count in 0...demo.input.count {
                try? await Task.sleep(for: .milliseconds(28))
                guard !Task.isCancelled, let self, case .data(var current) = self.viewState.demo else { return }
                current.shownCharacters = count
                self.viewState.demo = .data(current)
            }
        }
    }

    /// The tool key was tapped: convert, with a short "working" beat.
    func runDemo() {
        guard case .data(var demo) = viewState.demo, !demo.isConverted else { return }
        demoTask?.cancel()
        demo.shownCharacters = demo.input.count
        demo.isConverted = true
        viewState.demo = .loading
        demoTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(750))
            guard !Task.isCancelled else { return }
            self?.viewState.demo = .data(demo)
        }
    }

    // MARK: - Summary

    var summary: [OnboardingSummaryItem] {
        let profile = self.profile
        var items = [OnboardingSummaryItem(
            icon: "globe",
            label: String(localized: "App language"),
            value: AppLanguage.nativeName(AppLanguage.code)
        )]
        if let typing = profile.typing {
            items.append(OnboardingSummaryItem(
                icon: "keyboard",
                label: String(localized: "You type", comment: "Onboarding summary: how the person types"),
                value: typing == .english
                    ? String(localized: "English")
                    : String(localized: "\(typing.mixName) → English", comment: "Onboarding summary, e.g. Singlish → English; %@ is a name like Singlish")
            ))
        }
        items.append(OnboardingSummaryItem(
            icon: "character.bubble",
            label: String(localized: "Translate into", comment: "Onboarding summary and Settings row: the language copied messages are translated into"),
            value: profile.translateLanguage.displayName
        ))
        if !profile.goals.isEmpty {
            items.append(OnboardingSummaryItem(
                icon: "pencil.line",
                label: String(localized: "You write", comment: "Onboarding summary: what the person writes most"),
                value: profile.goals.map(\.title).formatted(.list(type: .and).locale(AppLanguage.locale))
            ))
        }
        items.append(OnboardingSummaryItem(
            icon: "theatermasks",
            label: String(localized: "Your tone", comment: "Onboarding summary: favourite tone"),
            value: profile.tone.title
        ))
        items.append(OnboardingSummaryItem(
            icon: "bolt",
            label: String(localized: "Quick tools", comment: "Settings row: the tools on the keyboard's one-tap strip"),
            value: profile.keyboardQuickTools.map(\.shortTitle).joined(separator: " · ")
        ))
        items.append(OnboardingSummaryItem(
            icon: "paintpalette",
            label: String(localized: "Keyboard", comment: "Settings section title"),
            value: String(localized: "\(settings.keyboardStyle.title) · \(settings.keyboardTheme.title)",
                          comment: "Keyboard appearance summary in Settings: keyboard style, then color theme")
        ))
        return items
    }
}

// MARK: - Tone preview

enum OnboardingToneExample {
    /// The message before a tone is applied.
    static var original: String {
        String(localized: "Can we move our call to Friday?", comment: "Onboarding demo: a short message before a tone is applied")
    }

    /// The same short message, as each tone would rewrite it.
    static func text(for tone: RefineMode) -> String {
        switch tone {
        case .formal: return String(localized: "Would it be possible to move our call to Friday?", comment: "Onboarding tone preview: formal")
        case .friendly: return String(localized: "Hey! Would Friday work better for our call? Totally fine either way.",
                                      comment: "Onboarding demo: the same message rewritten in a friendly, warmer tone")
        case .confident: return String(localized: "Let's move our call to Friday. That works best for me.", comment: "Onboarding tone preview: confident")
        case .casual: return String(localized: "Can we push the call to Friday?", comment: "Onboarding tone preview: casual")
        case .positive: return String(localized: "Friday could work even better for our call. Shall we move it?", comment: "Onboarding tone preview: positive")
        case .relaxed: return String(localized: "No rush, but could we do our call on Friday instead?", comment: "Onboarding tone preview: relaxed")
        case .direct: return String(localized: "Please move our call to Friday.", comment: "Onboarding tone preview: direct")
        case .worried: return String(localized: "Sorry to ask, but would it be okay to move our call to Friday?", comment: "Onboarding tone preview: worried")
        default: return original
        }
    }
}
