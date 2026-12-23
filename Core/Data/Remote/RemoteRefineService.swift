//
//  RemoteRefineService.swift
//  AiWriter — Core/Data/Remote
//
//  Calls the real backend: POST { user_input, type } to the endpoint from the
//  remote config (AppAPI.url) and returns the `result` string.
//
//  If a request fails, the config is downloaded again; when the endpoint has
//  changed, the request is retried once at the new address. So a server that
//  has moved or gone down is replaced on the user's very next tap.
//

import Foundation

struct RemoteRefineService: AIRefineService {

    private let client: APIClient
    private let config: RemoteConfigStore

    init(session: HTTPSession = URLSession(configuration: .ephemeral),
         config: RemoteConfigStore = .shared) {
        self.client = APIClient(session: session)
        self.config = config
    }

    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.emptyInput }
        // Translate: { type: "Translate", target_language: "Sinhala" }.
        if mode == .translate {
            let language = Language.with(code: targetLanguage)?.name ?? "English"
            do {
                return try await send(text, type: Self.translateType, targetLanguage: language)
            } catch {
                guard !Task.isCancelled, Self.mayMeanServerMoved(error) else { throw error }
                guard await config.refresh() else { throw error }
                return try await send(text, type: Self.translateType, targetLanguage: language)
            }
        }
        // Write for a situation: { type: "Compose", situation: "leaveRequest" }.
        if mode == .compose {
            let situation = WritingSituation(rawValue: targetLanguage ?? "")?.serverName ?? ""
            do {
                return try await send(text, type: Self.composeType, situation: situation)
            } catch {
                guard !Task.isCancelled, Self.mayMeanServerMoved(error) else { throw error }
                guard await config.refresh() else { throw error }
                return try await send(text, type: Self.composeType, situation: situation)
            }
        }
        // Tones: { type: "Tone", tone_type: "Formal" }.
        if let toneType = mode.serverToneType {
            do {
                return try await send(text, type: Self.toneType, toneType: toneType)
            } catch {
                guard !Task.isCancelled, Self.mayMeanServerMoved(error) else { throw error }
                guard await config.refresh() else { throw error }
                return try await send(text, type: Self.toneType, toneType: toneType)
            }
        }
        guard var type = mode.apiType else { throw APIError.notConfigured }
        // The server only knows "Simplify" once app.json says so; its
        // "Summarize" is the closest until then.
        if mode == .simplify, !config.current.serverSupportsSimplify { type = RefineMode.summarize.apiType ?? type }

        do {
            return try await send(text, type: type)
        } catch {
            guard !Task.isCancelled, Self.mayMeanServerMoved(error) else { throw error }
            // Only retry when the config really points somewhere new.
            guard await config.refresh() else { throw error }
            return try await send(text, type: type)
        }
    }

    /// Reply suggestions from KIVO's server: type "Reply", the input from
    /// ReplyFormat, and three replies back in `result`, one per line. Only used
    /// once app.json says the server supports it (features.serverReplies).
    func suggestReplies(to message: String, draft: String?) async throws -> [String] {
        let input = ReplyFormat.input(message: message, draft: draft)
        let answer: String
        do {
            answer = try await send(input, type: Self.replyType)
        } catch {
            guard !Task.isCancelled, Self.mayMeanServerMoved(error) else { throw error }
            guard await config.refresh() else { throw error }
            answer = try await send(input, type: Self.replyType)
        }
        let replies = ReplyFormat.parse(answer)
        guard !replies.isEmpty else { throw ReplyError.noReplies }
        return replies
    }

    /// The server's `type` for reply suggestions.
    static let replyType = "Reply"
    /// The server's `type` for tones; the tone itself goes in `tone_type`.
    static let toneType = "Tone"
    /// The server's `type` for translating; the language goes in `target_language`.
    static let translateType = "Translate"
    /// The server's `type` for writing a message; the situation goes in `situation`.
    static let composeType = "Compose"

    private func send(_ text: String, type: String, toneType: String? = nil,
                      targetLanguage: String? = nil, situation: String? = nil) async throws -> String {
        var headers: [String: String] = [:]
        if !AppAPI.apiKey.isEmpty { headers["Authorization"] = "Bearer \(AppAPI.apiKey)" }

        let response: KeyboardCallResponse = try await client.send(
            KeyboardCallBody(userInput: text, type: type, toneType: toneType, targetLanguage: targetLanguage,
                             situation: situation),
            to: AppAPI.url,
            method: .post,
            headers: headers,
            timeout: AppAPI.timeout
        )
        if let tokens = response.tokens { WritingStatsStore.recordServerTokens(tokens) }
        return response.result
    }

    /// Errors a moved or retired server would cause: no connection, not found,
    /// server errors, or a reply that isn't our JSON.
    private static func mayMeanServerMoved(_ error: Error) -> Bool {
        guard let apiError = error as? APIError else { return false }
        switch apiError {
        case .transport(let underlying):
            return (underlying as? URLError)?.code != .cancelled
        case .server(let status, _):
            return [404, 410, 421].contains(status) || status >= 500
        case .invalidResponse, .decodingFailed:
            return true
        case .notConfigured, .invalidURL, .encodingFailed, .emptyInput:
            return false
        }
    }
}

/// Request body: { "user_input": ..., "type": ... }
private nonisolated struct KeyboardCallBody: Encodable, Sendable {
    let userInput: String
    let type: String
    /// Only for type "Tone" (left out of the JSON otherwise).
    let toneType: String?
    /// Only for type "Translate": the language's English name.
    let targetLanguage: String?
    /// Only for type "Compose": the WritingSituation.
    let situation: String?

    enum CodingKeys: String, CodingKey {
        case userInput = "user_input"
        case type
        case toneType = "tone_type"
        case targetLanguage = "target_language"
        case situation
    }
}

/// Response: { "type": ..., "input": ..., "result": ... }, and, once the server
/// sends it, "usage": { "input_tokens": ..., "output_tokens": ... }.
private nonisolated struct KeyboardCallResponse: Decodable, Sendable {
    let result: String
    /// nil when the server doesn't say, or says it in another form.
    let tokens: Int?

    private struct Usage: Decodable {
        let input_tokens: Int
        let output_tokens: Int
    }
    private enum CodingKeys: String, CodingKey { case result, usage }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        result = try values.decode(String.self, forKey: .result)
        let usage = try? values.decodeIfPresent(Usage.self, forKey: .usage)
        tokens = usage.map { $0.input_tokens + $0.output_tokens }
    }
}
