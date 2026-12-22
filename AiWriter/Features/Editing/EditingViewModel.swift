//
//  EditingViewModel.swift
//  AiWriter — Features/Editing
//
//  The Tools tab: every tool the keyboard has, run on the shared text —
//  writing tools (To English first), tones, "Write for a situation" and
//  reply suggestions for a message they got.
//

import Foundation
import Combine
import UIKit

// MARK: - ViewState

/// Replies suggested for the message in the text box.
struct EditingReplies: Equatable {
    let suggestions: [String]
    static let none = EditingReplies(suggestions: [])
}

enum EditingRepliesState {
    case loading
    case data(EditingReplies)
    case failure(Error)
}

struct EditingViewState {
    var result: WorkspaceResultState = .data(.idle)
    var replies: EditingRepliesState = .data(.none)
    /// The situation being written (shows progress on its chip).
    var runningSituation: WritingSituation? = nil
}

// MARK: - ViewModel

@MainActor
final class EditingViewModel: ObservableObject {

    @Published var viewState = EditingViewState()

    let workspace: WorkspaceStore
    private let service: AIRefineService
    private let replyService: ReplySuggesting
    private var lastMode: RefineMode = .grammar
    private var lastTarget: String?
    private var lastInput: String?
    private var task: Task<Void, Never>?
    private var replyTask: Task<Void, Never>?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(workspace: WorkspaceStore? = nil, service: AIRefineService? = nil, replyService: ReplySuggesting? = nil) {
        self.workspace = workspace ?? .shared
        self.service = service ?? AppServices.refine
        self.replyService = replyService ?? AppServices.replies
    }

    /// Writing tools in order: To English first, as on the keyboard.
    static let tools: [RefineMode] = [.transliterate] + RefineMode.tools

    /// The language Translate uses (picked in onboarding or Settings).
    var translateLanguage: Language { AppSettingsStore.shared.userProfile.translateLanguage }

    var useTextAction: ResultAction {
        ResultAction(title: String(localized: "Use text", comment: "Button: replace the editor text with the AI result"), icon: "text.insert") { [weak self] in self?.useResult() }
    }

    func run(_ mode: RefineMode) {
        viewState.runningSituation = nil
        runInput(workspace.text, mode: mode, target: mode == .translate ? translateLanguage.code : nil)
    }

    /// "Write for a situation": the text in the box is the idea.
    func compose(_ situation: WritingSituation) {
        viewState.runningSituation = situation
        runInput(workspace.text, mode: .compose, target: situation.rawValue)
    }

    private func runInput(_ input: String, mode: RefineMode, target: String?) {
        task?.cancel()
        lastMode = mode
        lastTarget = target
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
                let output = try await service.refine(input, mode: mode, targetLanguage: target, source: nil)
                if Task.isCancelled { return }
                viewState.runningSituation = nil
                viewState.result = .data(.result(AIResult(text: output, mode: mode, note: OwnKeyNotice.take()?.message)))
                FirstWinGate.shared.recordSuccess(input: input, output: output)
            } catch is CancellationError {
            } catch AIConsentError.required {
                if Task.isCancelled { return }
                viewState.result = .data(.idle)
                AIConsentCenter.shared.request { [weak self] in self?.regenerate() }
            } catch {
                if Task.isCancelled { return }
                viewState.runningSituation = nil
                viewState.result = .failure(error)
            }
        }
    }

    func regenerate() { runInput(lastInput ?? workspace.text, mode: lastMode, target: lastTarget) }

    // MARK: - Reply to a message

    /// Three replies to the message in the text box (a message they got).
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

    /// A suggested reply goes into the text box (to edit, then copy).
    func useReply(_ reply: String) {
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

    func useResult() {
        guard let result = viewState.result.pendingResult else { return }
        workspace.text = result.text
        viewState.result = .data(.idle)
    }

    func dismissResult() {
        task?.cancel()
        viewState.result = .data(.idle)
    }

    /// Text from Apple's Paste button (no "Allow Paste" question).
    func paste(_ string: String) {
        if !string.isEmpty { workspace.append(string) }
    }
}
