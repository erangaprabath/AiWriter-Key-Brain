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

        viewState.result = .loading(mode)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                let output = try await service.refine(input, mode: mode, targetLanguage: language, source: source)
                if Task.isCancelled { return }
                viewState.result = .data(.result(AIResult(text: output, mode: mode)))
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
