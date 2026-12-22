//
//  AIWriterViewModel.swift
//  AiWriter — Features/AIWriter
//
//  The Write tab (home dashboard): compose, run tools, translate, and nudge
//  keyboard setup until it's done.
//

import Foundation
import Combine
import UIKit

/// The home screen's greeting: the time of day, its icon, and the name.
struct HomeGreeting: Equatable {
    let text: String
    let symbol: String
    let name: String?
}

/// The big card at the top of the Write tab: the tool for what they said
/// they need in onboarding. To English first, then Fix Grammar, otherwise one
/// of their other picks (chosen once at random and kept).
struct SignatureTool: Equatable {
    let goal: HelpGoal
    let mode: RefineMode
    /// For Translate: their language.
    let language: Language?
    let title: String
    let detail: String
    let button: String
    /// Text made for this tool, shown in the empty editor and run when it's empty.
    let example: String

    static func current(profile: UserProfile = AppSettingsStore.shared.userProfile,
                        defaults: UserDefaults = .standard) -> SignatureTool {
        make(goal: goal(for: profile.helpGoals, defaults: defaults), profile: profile)
    }

    /// To English, then Grammar; otherwise a random other pick, kept until the answers change.
    /// No answers (from before the question existed): To English, as it always was.
    static func goal(for picked: [HelpGoal], defaults: UserDefaults = .standard) -> HelpGoal {
        if picked.isEmpty || picked.contains(.toEnglish) { return .toEnglish }
        if picked.contains(.grammar) { return .grammar }
        // Reply ideas need a copied message, so they can't be the Write tab's card.
        let others = picked.filter { $0 == .natural || $0 == .readMessages }
        let pool: [HelpGoal] = others.isEmpty ? [.natural, .readMessages] : others
        let key = "write.signature." + picked.map(\.rawValue).sorted().joined(separator: ",")
        if let saved = defaults.string(forKey: key).flatMap(HelpGoal.init(rawValue:)), pool.contains(saved) { return saved }
        let chosen = pool.randomElement() ?? .natural
        defaults.set(chosen.rawValue, forKey: key)
        return chosen
    }

    private static func make(goal: HelpGoal, profile: UserProfile) -> SignatureTool {
        switch goal {
        case .grammar:
            return SignatureTool(goal: goal, mode: .grammar, language: nil,
                                 title: String(localized: "Fix every mistake", comment: "Write tab signature card title (Fix Grammar)"),
                                 detail: String(localized: "Spelling, grammar and punctuation, fixed in one tap. Your words stay yours.", comment: "Write tab signature card text (Fix Grammar)"),
                                 button: RefineMode.grammar.title,
                                 example: OnboardingTry.grammarSample.typed)
        case .natural:
            return SignatureTool(goal: goal, mode: .improve, language: nil,
                                 title: String(localized: "Sound more natural", comment: "Write tab signature card title (Improve)"),
                                 detail: String(localized: "Clearer, friendlier wording that keeps what you meant.", comment: "Write tab signature card text (Improve)"),
                                 button: RefineMode.improve.title,
                                 example: TypingLanguage.english.sample.typed)
        case .readMessages:
            let language = profile.translateLanguage
            if language == .english {
                return SignatureTool(goal: goal, mode: .simplify, language: nil,
                                     title: String(localized: "Understand any message", comment: "Write tab signature card title (Simplify)"),
                                     detail: String(localized: "Paste a message you got and read it in plain, simple words.", comment: "Write tab signature card text (Simplify)"),
                                     button: RefineMode.simplify.title,
                                 example: OnboardingTry.receivedSample.message)
            }
            return SignatureTool(goal: goal, mode: .translate, language: language,
                                 title: String(localized: "Understand any message", comment: "Write tab signature card title (Translate)"),
                                 detail: String(localized: "Paste a message you got and read it in \(language.displayName).",
                                                comment: "Write tab signature card text (Translate); the argument is a language name"),
                                 button: String(localized: "Translate to \(language.displayName)", comment: "Write tab signature button; the argument is a language name"),
                                 example: OnboardingTry.translateSample)
        case .toEnglish, .replies:
            // Their way of typing, from onboarding ("Singlish"); the general text if unknown.
            let typing = profile.typing.flatMap { $0 == .english ? nil : $0 }
            return SignatureTool(goal: .toEnglish, mode: .transliterate, language: nil,
                                 title: String(localized: "Type the way you think"),
                                 detail: typing.map { typing in
                                     // Spanish and French have no separate "-glish" name.
                                     typing == .spanish || typing == .french
                                         ? String(localized: "Type in \(typing.languageName), even mixed with English. We turn it into natural English.",
                                                  comment: "Write tab signature card text (To English); the argument is a language, e.g. Spanish")
                                         : String(localized: "Type in \(typing.mixName) or \(typing.languageName), even mixed with English. We turn it into natural English.",
                                                  comment: "Write tab signature card text (To English); first argument e.g. Singlish, second e.g. Sinhala")
                                 } ?? String(localized: "Singlish, Hinglish, Arabizi or any mix. We detect it and give you natural English."),
                                 button: String(localized: "Convert to English"),
                                 example: (typing ?? .sinhala).sample.typed)
        }
    }
}

// MARK: - State Enums

enum DashboardSetupState {
    case loading
    case data(KeyboardSetupStatus)
    case failure(Error)
}

// MARK: - ViewState

struct AIWriterViewState {
    var result: WorkspaceResultState = .data(.idle)
    var setup: DashboardSetupState = .loading
    var showLanguages: Bool = false
}

// MARK: - ViewModel

@MainActor
final class AIWriterViewModel: ObservableObject {

    @Published var viewState = AIWriterViewState()

    /// Featured on the dashboard grid, in order.
    static let quickModes: [RefineMode] = [.improve, .grammar, .rephrase, .summarize, .makeLonger, .humanize]

    let workspace: WorkspaceStore
    private let service: AIRefineService
    private var lastMode: RefineMode = .improve
    private var lastLanguage: String?
    private var lastSource: String?
    private var lastInput: String?
    private var task: Task<Void, Never>?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(workspace: WorkspaceStore? = nil, service: AIRefineService? = nil) {
        self.workspace = workspace ?? .shared
        self.service = service ?? AppServices.refine
    }

    // MARK: - Load

    func loadSetup() async {
        viewState.setup = .data(KeyboardSetup.currentStatus())
    }

    /// "Good evening" with a moon, and their name once they've told us it.
    var greeting: HomeGreeting {
        let hour = Calendar.current.component(.hour, from: Date())
        let name = AppSettingsStore.shared.userProfile.firstName.map { $0.prefix(1).uppercased() + $0.dropFirst() }
        let text: String, symbol: String
        switch hour {
        case 5..<12:  (text, symbol) = (String(localized: "Good morning"), "sun.horizon.fill")
        case 12..<17: (text, symbol) = (String(localized: "Good afternoon"), "sun.max.fill")
        default:      (text, symbol) = (String(localized: "Good evening"), "moon.stars.fill")
        }
        // "Good Evening" in English. Other languages keep their own rules
        // (Spanish writes "Buenas noches"; Japanese has no capitals).
        let shown = AppLanguage.code == "en" ? text.capitalized(with: AppLanguage.locale) : text
        return HomeGreeting(text: shown, symbol: symbol, name: name)
    }

    // MARK: - Result actions

    var useTextAction: ResultAction {
        ResultAction(title: String(localized: "Use text", comment: "Button: replace the editor text with the AI result"), icon: "text.insert") { [weak self] in self?.useResult() }
    }

    /// Offered unless the result is already humanized.
    var humanizeAction: ResultAction? {
        guard viewState.result.pendingResult?.mode != .humanize else { return nil }
        return ResultAction(title: String(localized: "Humanize"), icon: "person.wave.2") { [weak self] in self?.humanizeResult() }
    }

    // MARK: - Actions

    func run(_ mode: RefineMode, language: String? = nil, source: String? = nil) {
        runInput(workspace.text, mode: mode, language: language, source: source)
    }

    private func runInput(_ input: String, mode: RefineMode, language: String?, source: String?) {
        task?.cancel()
        lastMode = mode
        lastLanguage = language
        lastSource = source
        lastInput = input

        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            viewState.result = .failure(APIError.emptyInput)
            return
        }

        guard FirstWinGate.shared.mayRun() else { return }

        viewState.result = .loading(mode)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                _ = OwnKeyNotice.take()   // only this request's notice
                let output = try await service.refine(input, mode: mode, targetLanguage: language, source: source)
                if Task.isCancelled { return }
                viewState.result = .data(.result(AIResult(text: output, mode: mode, note: OwnKeyNotice.take()?.message)))
                FirstWinGate.shared.recordSuccess(input: input, output: output)
            } catch is CancellationError {
            } catch AIConsentError.required {
                if Task.isCancelled { return }
                viewState.result = .data(.idle)
                AIConsentCenter.shared.request { [weak self] in self?.regenerate() }
            } catch {
                if Task.isCancelled { return }
                viewState.result = .failure(error)
            }
        }
    }

    /// Re-runs the last request on the same input (also used by "Try again").
    func regenerate() {
        runInput(lastInput ?? workspace.text, mode: lastMode, language: lastLanguage, source: lastSource)
    }

    /// Humanize the current result text.
    func humanizeResult() {
        guard let result = viewState.result.pendingResult else { return }
        runInput(result.text, mode: .humanize, language: nil, source: nil)
    }

    /// Replace the editor text with the result.
    func useResult() {
        guard let result = viewState.result.pendingResult else { return }
        workspace.text = result.text
        workspace.attachments.removeAll()
        viewState.result = .data(.idle)
    }

    func dismissResult() {
        task?.cancel()
        viewState.result = .data(.idle)
    }

    /// The Write tab's signature card for their answers in onboarding.
    var signature: SignatureTool { SignatureTool.current() }

    /// The grid without the signature card's tool (it's right above), topped
    /// back up to six so the rows stay full.
    func quickModes(without signature: SignatureTool) -> [RefineMode] {
        let modes = Self.quickModes.filter { $0 != signature.mode }
        guard modes.count < Self.quickModes.count else { return modes }
        let spare = [RefineMode.simplify, .explain].first { $0 != signature.mode && !modes.contains($0) }
        return modes + [spare].compactMap { $0 }
    }

    /// The signature tool, on their text or, with an empty editor, on the
    /// example shown there (so a new user can try it in one tap).
    func runSignature() {
        let tool = signature
        let typed = workspace.text.trimmingCharacters(in: .whitespacesAndNewlines)
        runInput(typed.isEmpty ? tool.example : workspace.text, mode: tool.mode, language: tool.language?.code, source: nil)
    }

    func translate(to language: Language) {
        viewState.showLanguages = false
        run(.translate, language: language.code)
    }

    /// Text from Apple's Paste button (no "Allow Paste" question).
    func paste(_ string: String) {
        if !string.isEmpty { workspace.append(string) }
    }

    func importText(_ extracted: DocumentTextExtractor.Extracted, name: String) {
        workspace.append(extracted.text)
        workspace.addAttachment(Attachment(name: name, sizeText: extracted.sizeText, symbol: extracted.symbol))
    }
}
