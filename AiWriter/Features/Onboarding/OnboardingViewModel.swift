//
//  OnboardingViewModel.swift
//  AiWriter — Features/Onboarding
//
//  A short, personal setup on first launch (replayable from Settings):
//  app language → name → what they want help with → how they type → a
//  hands-on try → what they write → their tone → quick tools → keyboard look
//  → a summary. Steps that don't fit their answers are left out (no "How do
//  you type?" for someone who only wants grammar fixed). Each answer shapes the next steps
//  and is saved (UserProfile) so the app and the keyboard can tailor
//  themselves.
//

import Foundation
import Combine

// MARK: - Steps

enum OnboardingStep: Int, CaseIterable, Identifiable {
    case language, name, help, typing, tryIt, translateTo, goals, tone, quickTools, aiKey, customize, ready

    var id: Int { rawValue }

    /// The steps for these answers. With nothing picked yet, all of them.
    static func steps(for profile: UserProfile) -> [OnboardingStep] {
        let help = profile.helpGoals
        guard !help.isEmpty else { return allCases }
        return allCases.filter { step in
            switch step {
            // Only people who type in their own language pick how.
            case .typing: return help.contains(.toEnglish)
            // Translating messages they get, or typing in their language.
            case .translateTo: return help.contains(.readMessages) || help.contains(.toEnglish)
            default: return true
            }
        }
    }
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

/// One "try it" tab: what they picked becomes a real Key Brain run on a
/// ready-made example, which they can change before tapping the key.
struct OnboardingTry: Identifiable, Equatable {
    enum Kind: Equatable {
        case tool(RefineMode, target: String?, source: String?)
        case replies
    }

    let goal: HelpGoal
    let kind: Kind
    /// The example the box starts with.
    let sample: String
    /// Key Brain's answer for the example, shown when they don't allow AI yet.
    let exampleOutput: String?
    let exampleReplies: [String]
    var input: String

    var id: String { goal.rawValue }

    /// The key's name: Fix Grammar, Improve, To English, Translate, Reply…
    var toolTitle: String {
        switch kind {
        case .tool(let mode, _, _): return mode.title
        case .replies: return QuickTool.reply.title
        }
    }

    /// Key Brain's icon for the key (nil: Reply, which uses a symbol).
    var toolMode: RefineMode? {
        if case .tool(let mode, _, _) = kind { return mode }
        return nil
    }

    /// Their own writing, or a message they got.
    var isReceivedMessage: Bool { goal == .readMessages || goal == .replies }

    /// Grammar fixes show which words changed.
    var highlightsChanges: Bool { toolMode == .grammar }

    /// Still the example: the key shows the written-out answer, no AI.
    var isExampleText: Bool {
        input.trimmingCharacters(in: .whitespacesAndNewlines) == sample
    }

    // Sample text (not translated): what people type, and Key Brain's answer.
    static let grammarSample = (typed: "i has went to the meeting yesterday but nobody were their",
                                fixed: "I went to the meeting yesterday, but nobody was there.")
    static let receivedSample = (message: "Per our discussion, kindly revert at the earliest with the requisite documents so we can expedite the process.",
                                 simple: "Please send the documents soon so we can move faster.")
    /// The message the Translate tab starts with, and its translation into
    /// each language (written out, so the example always reads right).
    static let translateSample = "The meeting tomorrow is moved to 3 pm. Please bring the signed documents."
    static let translations: [String: String] = [
        "si": "හෙට රැස්වීම ප.ව. 3.00ට මාරු කළා. කරුණාකර අත්සන් කළ ලේඛන රැගෙන එන්න.",
        "ta": "நாளைய கூட்டம் மாலை 3 மணிக்கு மாற்றப்பட்டுள்ளது. தயவுசெய்து கையொப்பமிட்ட ஆவணங்களைக் கொண்டு வாருங்கள்.",
        "hi": "कल की बैठक अब दोपहर 3 बजे होगी। कृपया हस्ताक्षर किए हुए दस्तावेज़ साथ लाएँ।",
        "ur": "کل کا اجلاس اب سہ پہر 3 بجے ہوگا۔ براہ کرم دستخط شدہ دستاویزات ساتھ لائیں۔",
        "bn": "আগামীকালের সভা বিকেল ৩টায় সরানো হয়েছে। অনুগ্রহ করে স্বাক্ষর করা কাগজপত্র নিয়ে আসবেন।",
        "ml": "നാളത്തെ യോഗം ഉച്ചകഴിഞ്ഞ് 3 മണിയിലേക്ക് മാറ്റി. ദയവായി ഒപ്പിട്ട രേഖകൾ കൊണ്ടുവരിക.",
        "ne": "भोलिको बैठक दिउँसो ३ बजेमा सारिएको छ। कृपया हस्ताक्षर गरिएका कागजातहरू लिएर आउनुहोस्।",
        "ar": "تم نقل اجتماع الغد إلى الساعة 3 عصرًا. يُرجى إحضار المستندات الموقّعة.",
        "ja": "明日の会議は午後3時に変更になりました。署名済みの書類をお持ちください。",
        "zh": "明天的会议改到下午3点了。请带上签好字的文件。",
        "ko": "내일 회의가 오후 3시로 변경되었습니다. 서명한 서류를 가져와 주세요.",
        "es": "La reunión de mañana se cambió a las 3 de la tarde. Por favor, trae los documentos firmados.",
        "fr": "La réunion de demain est déplacée à 15 h. Merci d'apporter les documents signés.",
        "de": "Die Besprechung morgen wurde auf 15 Uhr verlegt. Bitte bring die unterschriebenen Unterlagen mit.",
        "it": "La riunione di domani è stata spostata alle 15. Per favore, porta i documenti firmati.",
        "pt": "A reunião de amanhã foi remarcada para as 15h. Por favor, traga os documentos assinados.",
        "ru": "Завтрашнюю встречу перенесли на 15:00. Пожалуйста, принесите подписанные документы.",
        "tr": "Yarınki toplantı saat 15.00'e alındı. Lütfen imzalı belgeleri getirin.",
        "id": "Rapat besok dipindah ke pukul 15.00. Tolong bawa dokumen yang sudah ditandatangani.",
    ]
    static let replySample = (message: "Hey! Are you free for a quick call tomorrow afternoon?",
                              replies: ["Sure! What time works for you?",
                                        "Tomorrow afternoon works. How about 3 pm?",
                                        "Sorry, I'm busy tomorrow. Could we do Thursday?"])

    init(goal: HelpGoal, profile: UserProfile) {
        self.goal = goal
        var replies: [String] = []
        switch goal {
        case .grammar:
            kind = .tool(.grammar, target: nil, source: nil)
            sample = Self.grammarSample.typed
            exampleOutput = Self.grammarSample.fixed
        case .natural:
            let english = TypingLanguage.english.sample
            kind = .tool(.improve, target: nil, source: nil)
            sample = english.typed
            exampleOutput = english.english
        case .toEnglish:
            let typing = profile.typing.flatMap { $0 == .english ? nil : $0 } ?? .sinhala
            kind = .tool(.transliterate, target: nil, source: typing.mixName)
            sample = typing.sample.typed
            exampleOutput = typing.sample.english
        case .readMessages:
            // Into their language; people who read English (or a language
            // with no written-out example) get it in simple words.
            let language = profile.translateLanguage
            if language != .english, let translated = Self.translations[language.code] {
                kind = .tool(.translate, target: language.code, source: nil)
                sample = Self.translateSample
                exampleOutput = translated
            } else {
                kind = .tool(.simplify, target: nil, source: nil)
                sample = Self.receivedSample.message
                exampleOutput = Self.receivedSample.simple
            }
        case .replies:
            kind = .replies
            sample = Self.replySample.message
            exampleOutput = nil
            replies = Self.replySample.replies
        }
        exampleReplies = replies
        input = sample
    }
}

/// Every tab for their answers, and the one on screen.
struct OnboardingDemo: Equatable {
    var tries: [OnboardingTry]
    var selected: HelpGoal

    /// With nothing picked, the To English demo (Key Brain's signature).
    init(profile: UserProfile) {
        let goals = HelpGoal.allCases.filter(profile.helpGoals.contains)
        tries = (goals.isEmpty ? [.toEnglish] : goals).map { OnboardingTry(goal: $0, profile: profile) }
        selected = tries[0].goal
    }

    var current: OnboardingTry {
        tries.first { $0.goal == selected } ?? tries[0]
    }

    mutating func setInput(_ text: String) {
        guard let index = tries.firstIndex(where: { $0.goal == selected }) else { return }
        tries[index].input = text
    }
}

/// What the key gave back.
enum OnboardingTryResult: Equatable {
    case idle
    /// `isExample`: the ready-made answer, shown without AI.
    case text(input: String, output: String, isExample: Bool)
    case replies([String], isExample: Bool)
}

/// "You've tried it enough here": onboarding's real runs are capped.
enum OnboardingTryError: LocalizedError {
    case limit

    var errorDescription: String? {
        String(localized: "You've tried Key Brain here. Add the keyboard to use it everywhere.",
               comment: "Onboarding demo: shown after the free tries in onboarding are used")
    }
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
    case loading
    case data(OnboardingDemo)
    case failure(Error)
}

/// The tab's run: Key Brain working, its answer, or what went wrong.
enum OnboardingTryRunState {
    case loading
    case data(OnboardingTryResult)
    case failure(Error)
}

// MARK: - ViewState

struct OnboardingViewState {
    var step: OnboardingStep = .language
    var languages: OnboardingLanguagesState = .loading
    var profile: OnboardingProfileState = .loading
    var demo: OnboardingDemoState = .loading
    var tryRun: OnboardingTryRunState = .data(.idle)
    /// The key was tapped before AI processing was allowed: ask on the spot.
    var asksAIConsent = false
    /// The last quick-tool tap was refused (already three, or the last one).
    var quickToolLimitReached = false
    var aiKey: OnboardingAIKeyState = .loading
    /// The AI keys screen is open over onboarding, on this provider's tab.
    var keySetupProvider: AIProvider? = nil
    /// The provider's key page (Google AI Studio), open inside the app.
    var keyPageProvider: AIProvider? = nil
    /// The AI keys screen opens on its "Paste your key" card (back from the key page).
    var keySetupOffersPaste = false

    /// The steps for their answers so far (see OnboardingStep.steps(for:)).
    var steps: [OnboardingStep] = OnboardingStep.allCases

    var isFirst: Bool { step == steps.first }
    var isLast: Bool { step == steps.last }
    /// The free key step with no key yet: the main button gets the key, and
    /// a quiet "Later" beside it moves on. A plain "Continue" here read as
    /// "set it up" and skipped the step.
    var asksForKey: Bool {
        guard step == .aiKey, case .data(let aiKey) = aiKey else { return false }
        return aiKey.connected == nil
    }
    /// Where the current step sits in `steps`, for the progress bar.
    var stepIndex: Int { steps.firstIndex(of: step) ?? 0 }
}

// MARK: - ViewModel

@MainActor
final class OnboardingViewModel: ObservableObject {

    @Published var viewState = OnboardingViewState()

    private let onComplete: () -> Void
    private let settings = AppSettingsStore.shared
    private var demoTask: Task<Void, Never>?
    private let refineService: AIRefineService = AppServices.refine
    private let replyService: ReplySuggesting = AppServices.replies
    /// Real runs in onboarding, kept in the Keychain so replaying onboarding
    /// or reinstalling isn't a way around the free rewrites.
    private let tryCounter: FreeRunCounting = KeychainFreeRunCounter(account: "onboardingTries")
    static let maxTries = 10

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
        viewState.steps = OnboardingStep.steps(for: profile)
        viewState.demo = .data(OnboardingDemo(profile: profile))
        #if DEBUG
        // Screenshots and design checks: KB_ONBOARDING_STEP=3 opens "Try it".
        if let raw = ProcessInfo.processInfo.environment["KB_ONBOARDING_STEP"].flatMap(Int.init),
           let step = OnboardingStep(rawValue: raw) {
            goTo(step)
            if ProcessInfo.processInfo.environment["KB_ONBOARDING_RUN_DEMO"] != nil {
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(2.5))
                    self?.runTry()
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
        if step == .aiKey { Task { await loadAIKey() } }
    }

    // MARK: - Free Gemini key

    /// Whether a key is already in use, and the Own Key plan's price.
    func loadAIKey() async {
        let showsPlans = !TestBuild.isActive
        var aiKey = OnboardingAIKey(connected: OwnKeyRouting.activeProvider(), planPrice: nil, showsPlans: showsPlans)
        #if DEBUG
        // Design checks: KB_ONBOARDING_NO_KEY=1 shows the free key guide even
        // with a key saved on this device.
        if ProcessInfo.processInfo.environment["KB_ONBOARDING_NO_KEY"] != nil { aiKey.connected = nil }
        #endif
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
        viewState.keySetupOffersPaste = false
        viewState.keySetupProvider = provider
    }

    /// "Open Google AI Studio": the key page inside the app, as in Settings.
    func openKeyPage(_ provider: AIProvider) {
        viewState.keyPageProvider = provider
    }

    /// Back from the key page: the AI keys screen with its "Paste your key"
    /// card, as in Settings.
    func keyPageClosed() {
        guard let provider = viewState.keyPageProvider else { return }
        viewState.keyPageProvider = nil
        viewState.keySetupOffersPaste = true
        viewState.keySetupProvider = provider
    }

    /// The AI keys screen closed: show whether a key is now connected.
    func keySetupClosed() {
        viewState.keySetupProvider = nil
        Task { await loadAIKey() }
    }

    func advance() {
        let steps = viewState.steps
        guard let index = steps.firstIndex(of: viewState.step), index + 1 < steps.count else {
            finish()
            return
        }
        goTo(steps[index + 1])
    }

    func back() {
        let steps = viewState.steps
        guard let index = steps.firstIndex(of: viewState.step), index > 0 else { return }
        goTo(steps[index - 1])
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

    /// Picks or unpicks something they want help with. Steps that no longer
    /// apply drop out, and the demo and quick tools follow the answer.
    func toggleHelp(_ goal: HelpGoal) {
        update { profile in
            var help = profile.helpGoals
            if let index = help.firstIndex(of: goal) {
                help.remove(at: index)
            } else {
                help.append(goal)
            }
            profile.helpWith = help
            // The quick strip follows the new answer (they can still change it
            // on the Quick tools step), also when onboarding is replayed.
            profile.resetQuickTools()
            if !help.isEmpty && !help.contains(.toEnglish) {
                // Not typing in another language: they write in English.
                profile.typing = .english
            } else if help.contains(.toEnglish) && profile.typing == .english {
                // Guess their language again from the app's, as on first launch.
                profile.typing = TypingLanguage.allCases.first { $0 != .english && $0.languageCode == AppLanguage.code }
            }
        }
        viewState.steps = OnboardingStep.steps(for: profile)
        rebuildDemo()
    }

    func chooseTyping(_ typing: TypingLanguage) {
        update { $0.typing = typing }
        rebuildDemo()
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

    // MARK: - Demo (real Key Brain runs on a ready-made example)

    private func rebuildDemo() {
        demoTask?.cancel()
        viewState.demo = .data(OnboardingDemo(profile: profile))
        viewState.tryRun = .data(.idle)
        viewState.asksAIConsent = false
    }

    private var demo: OnboardingDemo? {
        if case .data(let demo) = viewState.demo { return demo }
        return nil
    }

    /// Another tab: its example, nothing run yet.
    func selectTry(_ goal: HelpGoal) {
        guard var demo, demo.selected != goal else { return }
        demoTask?.cancel()
        demo.selected = goal
        viewState.demo = .data(demo)
        viewState.tryRun = .data(.idle)
        viewState.asksAIConsent = false
    }

    /// They changed the example: the old answer no longer fits.
    func updateTryInput(_ text: String) {
        guard var demo else { return }
        demo.setInput(text)
        viewState.demo = .data(demo)
        if case .data(.idle) = viewState.tryRun {} else {
            demoTask?.cancel()
            viewState.tryRun = .data(.idle)
        }
    }

    /// Back to the box and the key, with the same text.
    func editTry() {
        demoTask?.cancel()
        viewState.tryRun = .data(.idle)
    }

    /// The key. On the example it shows Key Brain's written-out answer after
    /// a short beat (no AI, no consent needed, always reads right). On their
    /// own text it runs Key Brain for real, asking for AI processing first if
    /// it isn't allowed yet. Real runs don't use the free rewrites, but there
    /// are only `maxTries` of them.
    func runTry() {
        guard let current = demo?.current else { return }
        let input = current.input.trimmingCharacters(in: .whitespacesAndNewlines)
        if current.isExampleText {
            showExampleAnswer(for: current)
            return
        }
        guard !input.isEmpty else {
            viewState.tryRun = .failure(APIError.emptyInput)
            return
        }
        guard AppSettingsStore.shared.aiConsent == .granted else {
            viewState.asksAIConsent = true
            return
        }
        let used = tryCounter.load()
        guard SubscriptionManager.shared.hasAccess || used < Self.maxTries else {
            viewState.tryRun = .failure(OnboardingTryError.limit)
            return
        }
        viewState.asksAIConsent = false
        viewState.tryRun = .loading
        demoTask?.cancel()
        let refine = refineService
        let replies = replyService
        demoTask = Task { [weak self] in
            do {
                let result: OnboardingTryResult
                switch current.kind {
                case .tool(let mode, let target, let source):
                    let output = try await refine.refine(input, mode: mode, targetLanguage: target, source: source)
                    result = .text(input: input, output: output, isExample: false)
                case .replies:
                    result = .replies(try await replies.suggestReplies(to: input, draft: nil), isExample: false)
                }
                guard !Task.isCancelled, let self else { return }
                self.tryCounter.save(used + 1)
                self.viewState.tryRun = .data(result)
            } catch is CancellationError {
            } catch AIConsentError.required {
                guard !Task.isCancelled, let self else { return }
                self.viewState.tryRun = .data(.idle)
                self.viewState.asksAIConsent = true
            } catch {
                guard !Task.isCancelled, let self else { return }
                self.viewState.tryRun = .failure(error)
            }
        }
    }

    /// "Allow and try": the same consent as the AI processing screen (which
    /// then isn't shown again after onboarding), and the run they asked for.
    func allowAIAndTry() {
        AIConsentCenter.shared.set(.granted)
        viewState.asksAIConsent = false
        runTry()
    }

    private func showExampleAnswer(for current: OnboardingTry) {
        demoTask?.cancel()
        viewState.asksAIConsent = false
        viewState.tryRun = .loading
        demoTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(750))
            guard !Task.isCancelled, let self else { return }
            if current.kind == .replies {
                self.viewState.tryRun = .data(.replies(current.exampleReplies, isExample: false))
            } else {
                self.viewState.tryRun = .data(.text(input: current.sample, output: current.exampleOutput ?? current.sample,
                                                    isExample: false))
            }
        }
    }

    /// "Not now": Key Brain's ready-made answer for the example, no AI. The
    /// consent stays unanswered, so it's asked again after onboarding.
    func showTryExample() {
        guard var demo else { return }
        viewState.asksAIConsent = false
        demo.setInput(demo.current.sample)
        viewState.demo = .data(demo)
        let current = demo.current
        if current.kind == .replies {
            viewState.tryRun = .data(.replies(current.exampleReplies, isExample: true))
        } else if let output = current.exampleOutput {
            viewState.tryRun = .data(.text(input: current.sample, output: output, isExample: true))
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
        if !profile.helpGoals.isEmpty {
            items.append(OnboardingSummaryItem(
                icon: "sparkles",
                label: String(localized: "Help with", comment: "Onboarding summary: what the person wants Key Brain for"),
                value: HelpGoal.allCases.filter(profile.helpGoals.contains).map(\.title)
                    .formatted(.list(type: .and).locale(AppLanguage.locale))
            ))
        }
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
