//
//  AIRefineService.swift
//  AiWriter — Core/Domain/Services
//

import Foundation

protocol AIRefineService: Sendable {
    /// Transform `text` using `mode`.
    /// - `targetLanguage`: used by `.translate`.
    /// - `source`: used by `.transliterate` (e.g. "Singlish", "Hinglish").
    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String
}

extension AIRefineService {
    func refine(_ text: String, mode: RefineMode) async throws -> String {
        try await refine(text, mode: mode, targetLanguage: nil, source: nil)
    }
    func refine(_ text: String, mode: RefineMode, targetLanguage: String?) async throws -> String {
        try await refine(text, mode: mode, targetLanguage: targetLanguage, source: nil)
    }
}
