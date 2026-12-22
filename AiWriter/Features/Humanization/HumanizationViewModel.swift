//
//  HumanizationViewModel.swift
//  AiWriter — Features/Humanization
//

import Foundation
import Combine
import UIKit

// MARK: - Models

struct HumanizeBenefit: Identifiable {
    let id: String
    let icon: String
    let title: String

    static let all: [HumanizeBenefit] = [
        HumanizeBenefit(id: "rhythm", icon: "waveform.path", title: String(localized: "Natural, varied rhythm")),
        HumanizeBenefit(id: "words", icon: "text.bubble", title: String(localized: "Plain, everyday words")),
        HumanizeBenefit(id: "meaning", icon: "checkmark.shield", title: String(localized: "Your meaning stays the same"))
    ]
}

// MARK: - ViewState

struct HumanizationViewState {
    var result: WorkspaceResultState = .data(.idle)
    let benefits: [HumanizeBenefit] = HumanizeBenefit.all
}

// MARK: - ViewModel

@MainActor
final class HumanizationViewModel: ObservableObject {

    @Published var viewState = HumanizationViewState()

    let workspace: WorkspaceStore
    private let service: AIRefineService
    private var lastInput: String?
    private var task: Task<Void, Never>?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(workspace: WorkspaceStore? = nil, service: AIRefineService? = nil) {
        self.workspace = workspace ?? .shared
        self.service = service ?? AppServices.refine
    }

    var useTextAction: ResultAction {
        ResultAction(title: String(localized: "Use text", comment: "Button: replace the editor text with the AI result"), icon: "text.insert") { [weak self] in self?.useResult() }
    }

    func humanize() {
        runInput(workspace.text)
    }

    private func runInput(_ input: String) {
        task?.cancel()
        lastInput = input

        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            viewState.result = .failure(APIError.emptyInput)
            return
        }

        guard FirstWinGate.shared.mayRun() else { return }

        viewState.result = .loading(.humanize)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                _ = OwnKeyNotice.take()   // only this request's notice
                let output = try await service.refine(input, mode: .humanize)
                if Task.isCancelled { return }
                viewState.result = .data(.result(AIResult(text: output, mode: .humanize, note: OwnKeyNotice.take()?.message)))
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

    func regenerate() { runInput(lastInput ?? workspace.text) }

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
