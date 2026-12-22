//
//  WorkspaceModels.swift
//  AiWriter — Features/Shared
//
//  Shared result + action state used by the Write, Tools and Humanize tabs.
//

import Foundation

struct AIResult: Equatable {
    let text: String
    let mode: RefineMode
    /// Something the user should know, e.g. their Gemini credit ran out and ChatGPT did it.
    var note: String? = nil
}

enum WorkspaceOutcome: Equatable {
    case idle
    case result(AIResult)
}

/// loading / data / failure per the feature-architecture pattern.
enum WorkspaceResultState {
    case loading(RefineMode)
    case data(WorkspaceOutcome)
    case failure(Error)

    var runningMode: RefineMode? {
        if case .loading(let mode) = self { return mode }
        return nil
    }
    var pendingResult: AIResult? {
        if case .data(.result(let result)) = self { return result }
        return nil
    }
    /// Changes whenever a new result, loading run or error appears — used to
    /// scroll the result into view.
    var scrollKey: String {
        switch self {
        case .loading(let mode): return "loading-\(mode.rawValue)"
        case .data(.idle): return "idle"
        case .data(.result(let result)): return "result-\(result.mode.rawValue)-\(result.text.hashValue)"
        case .failure: return "failure"
        }
    }
}

/// A button on the result card (e.g. "Use text", "Humanize").
struct ResultAction {
    let title: String
    let icon: String
    let action: () -> Void
}
