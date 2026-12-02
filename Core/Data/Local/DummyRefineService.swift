//
//  DummyRefineService.swift
//  AiWriter — Core/Data/Local
//
//  Offline fallback for modes the remote API doesn't support (tones, simplify,
//  translate, explain). Produces canned output via DummyResponder.
//

import Foundation

struct DummyRefineService: AIRefineService {

    var latency: Duration = .milliseconds(500)

    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.emptyInput }

        try? await Task.sleep(for: latency)
        try Task.checkCancellation()

        return DummyResponder.transform(trimmed, mode: mode, language: targetLanguage, source: source)
    }
}
