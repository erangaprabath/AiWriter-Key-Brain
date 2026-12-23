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

/// The main button on the Write tab: the tool for what they said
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
        // Tone's closest card is "Sound more natural".
        if picked.contains(.tone) { return .natural }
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
        case .natural, .tone:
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

/// What was in the editor before a tool (or Clear) changed it, for Undo.
struct WriteUndo: Equatable {
    let text: String
    let attachments: [Attachment]
    /// After Clear, Undo goes away as soon as they type something new.
    let isFromClear: Bool
}

/// The old words turning into the new ones, in the editor.
struct WriteMelt: Equatable, Identifiable {
    let id = UUID()
    let from: String
    let to: String
    let mode: RefineMode
}

/// Sections that only work with the user's own Gemini or ChatGPT key for now.
struct WriteOwnKeyNeeds: Equatable {
    var situations = false
    var translate = false
    var replies = false

    static func current() -> WriteOwnKeyNeeds {
        guard OwnKeyRouting.activeProvider() == nil else { return WriteOwnKeyNeeds() }
        let server = RemoteConfigStore.shared.current
        return WriteOwnKeyNeeds(situations: !server.serverSupportsCompose,
                                translate: !server.serverSupportsTranslate,
                                replies: !server.serverSupportsReplies)
    }
}

struct AIWriterViewState {
    var result: WorkspaceResultState = .data(.idle)
    var setup: DashboardSetupState = .loading
    /// Suggested replies for the message in the editor.
    var replies: EditingRepliesState = .data(.none)
    var undo: WriteUndo? = nil
    var melt: WriteMelt? = nil
    var showLanguages: Bool = false
    /// What KIVO AI can't do yet, so it needs the user's own key.
    var needsOwnKey = WriteOwnKeyNeeds()

    /// The replies card is only there while there's something to show.
    var showsReplies: Bool {
        if case .data(let replies) = replies { return !replies.suggestions.isEmpty }
        return true
    }
}

// MARK: - ViewModel

@MainActor
final class AIWriterViewModel: ObservableObject {

    @Published var viewState = AIWriterViewState()

    /// The first section, in order. Tones, situations and languages have their own.
    static let quickModes: [RefineMode] = [.improve, .grammar, .rephrase, .humanize, .summarize, .makeLonger, .simplify, .explain]

    let workspace: WorkspaceStore
    private let service: AIRefineService
    private let replyService: ReplySuggesting
    private var lastMode: RefineMode = .improve
    private var lastLanguage: String?
    private var lastSource: String?
    private var lastInput: String?
    private var task: Task<Void, Never>?
    private var replyTask: Task<Void, Never>?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(workspace: WorkspaceStore? = nil, service: AIRefineService? = nil, replyService: ReplySuggesting? = nil) {
        self.workspace = workspace ?? .shared
        self.service = service ?? AppServices.refine
        self.replyService = replyService ?? AppServices.replies
    }

    // MARK: - Load

    func loadSetup() async {
        viewState.setup = .data(KeyboardSetup.currentStatus())
        viewState.needsOwnKey = .current()
    }

    // MARK: - Actions

    func run(_ mode: RefineMode, language: String? = nil, source: String? = nil) {
        runInput(workspace.text, mode: mode, language: language, source: source)
    }

    /// - Parameter isRepeat: "Regenerate": Undo still goes back to their own text.
    private func runInput(_ input: String, mode: RefineMode, language: String?, source: String?, isRepeat: Bool = false) {
        task?.cancel()
        viewState.melt = nil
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
                show(output, from: input, mode: mode, keepsUndo: isRepeat)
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
        runInput(lastInput ?? workspace.text, mode: lastMode, language: lastLanguage, source: lastSource, isRepeat: true)
    }

    /// Puts the result in the editor, in place of their text (Undo brings it back).
    private func show(_ output: String, from input: String, mode: RefineMode, keepsUndo: Bool) {
        let old = workspace.text
        if !keepsUndo || viewState.undo == nil {
            viewState.undo = WriteUndo(text: old, attachments: workspace.attachments, isFromClear: false)
        }
        viewState.melt = WriteMelt(from: old.isEmpty ? input : old, to: output, mode: mode)
        workspace.text = output
        workspace.attachments.removeAll()
        viewState.result = .data(.result(AIResult(text: output, mode: mode, note: OwnKeyNotice.take()?.message)))
    }

    func finishMelt() {
        viewState.melt = nil
    }

    func undo() {
        guard let undo = viewState.undo else { return }
        task?.cancel()
        workspace.text = undo.text
        workspace.attachments = undo.attachments
        viewState.undo = nil
        viewState.melt = nil
        viewState.result = .data(.idle)
    }

    func clear() {
        task?.cancel()
        viewState.undo = WriteUndo(text: workspace.text, attachments: workspace.attachments, isFromClear: true)
        viewState.melt = nil
        viewState.result = .data(.idle)
        workspace.text = ""
        workspace.attachments.removeAll()
    }

    /// They started something new after Clear: the old text is gone for good.
    func textChanged(_ text: String) {
        if viewState.undo?.isFromClear == true, !text.isEmpty { viewState.undo = nil }
        // Replies to a message that's no longer there.
        if text.isEmpty, viewState.showsReplies { clearReplies() }
    }

    func copyText() {
        UIPasteboard.general.string = workspace.text
    }

    // MARK: - Situations

    /// The situation being written, for its chip.
    var runningSituation: WritingSituation? {
        guard viewState.result.runningMode == .compose else { return nil }
        return lastLanguage.flatMap(WritingSituation.init(rawValue:))
    }

    /// "Write for a situation": the text in the editor is the idea.
    func compose(_ situation: WritingSituation) {
        run(.compose, language: situation.rawValue)
    }

    // MARK: - Reply to a message

    /// Three replies to the message in the editor (a message they got).
    func suggestReplies() {
        let message = workspace.text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !message.isEmpty else {
            viewState.replies = .failure(ReplyError.noMessage)
            return
        }
        guard FirstWinGate.shared.mayRun() else { return }
        replyTask?.cancel()
        viewState.replies = .loading
        replyTask = Task { [weak self] in
            guard let self else { return }
            do {
                let replies = try await replyService.suggestReplies(to: message, draft: nil)
                if Task.isCancelled { return }
                viewState.replies = .data(EditingReplies(suggestions: replies))
                FirstWinGate.shared.recordSuccess()
            } catch is CancellationError {
            } catch AIConsentError.required {
                if Task.isCancelled { return }
                viewState.replies = .data(.none)
                AIConsentCenter.shared.request { [weak self] in self?.suggestReplies() }
            } catch {
                if Task.isCancelled { return }
                viewState.replies = .failure(error)
            }
        }
    }

    func useReply(_ reply: String) {
        viewState.undo = WriteUndo(text: workspace.text, attachments: workspace.attachments, isFromClear: false)
        workspace.text = reply
        viewState.replies = .data(.none)
    }

    func copyReply(_ reply: String) {
        UIPasteboard.general.string = reply
    }

    func clearReplies() {
        replyTask?.cancel()
        viewState.replies = .data(.none)
    }

    // MARK: - Signature tool

    /// The Write tab's signature card for their answers in onboarding.
    var signature: SignatureTool { SignatureTool.current() }

    /// The grid without the main button's tool (it's right above). To English
    /// takes its place, so the rows stay full.
    func quickModes(without signature: SignatureTool) -> [RefineMode] {
        let modes = Self.quickModes.filter { $0 != signature.mode }
        return modes.count < Self.quickModes.count ? [.transliterate] + modes : modes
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
