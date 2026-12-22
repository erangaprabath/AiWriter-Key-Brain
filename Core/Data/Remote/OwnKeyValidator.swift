//
//  OwnKeyValidator.swift
//  AiWriter — Core/Data/Remote
//
//  Checks a user's own API key with its provider and returns the text models
//  that key can use. It asks for the provider's model list, which is free and
//  read-only. Only the key is sent — none of the user's text — and it goes to
//  the provider directly, never to our server.
//

import Foundation

protocol OwnKeyValidating: Sendable {
    /// The text models `key` can use. Throws `OwnKeyError` when the provider
    /// doesn't accept the key.
    func availableModels(for key: String, provider: AIProvider) async throws -> [String]

    /// Sends a tiny test request to `model`. Throws `OwnKeyError` if it fails.
    func checkModel(_ model: String, key: String, provider: AIProvider) async throws
}

extension OwnKeyError {
    /// True when the failure is about the model itself (it doesn't exist,
    /// isn't allowed for this key, or can't write text), not about the key,
    /// the account or the connection.
    /// True when the provider is down or busy for a moment (503 overloaded,
    /// 500/502/504, or too many requests): another model or key may work.
    var isTemporary: Bool {
        switch self {
        case .rateLimited: return true
        case .unexpected(_, let status): return [500, 502, 503, 504].contains(status)
        default: return false
        }
    }

    var isModelProblem: Bool {
        switch self {
        case .modelUnavailable, .notAllowed, .emptyReply: return true
        case .unexpected(_, let status): return status == 400 || status == 404 || status == 422
        default: return false
        }
    }
}

struct RemoteOwnKeyValidator: OwnKeyValidating {

    private let session: HTTPSession

    init(session: HTTPSession = URLSession(configuration: .ephemeral)) {
        self.session = session
    }

    func checkModel(_ model: String, key: String, provider: AIProvider) async throws {
        try await OwnKeyRefineService(session: session, timeout: 25).checkModel(model, provider: provider, key: key)
    }

    func availableModels(for key: String, provider: AIProvider) async throws -> [String] {
        var request = URLRequest(url: provider.modelsURL,
                                 cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: 20)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        provider.authorize(&request, key: key)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            if Task.isCancelled || (error as? URLError)?.code == .cancelled { throw CancellationError() }
            if (error as? URLError)?.code == .timedOut { throw OwnKeyError.timedOut(provider) }
            throw OwnKeyError.network(provider)
        }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard (200..<300).contains(status) else {
            throw OwnKeyProviderErrors.error(for: provider, status: status, body: data, model: nil)
        }

        let list = (try? JSONDecoder().decode(ModelList.self, from: data)) ?? ModelList(models: nil, data: nil)
        let gemini = (list.models ?? [])
            // Only models that answer through generateContent, which is what the
            // tools call. (Older lists may not say; then keep the model.)
            .filter { $0.supportedGenerationMethods?.contains("generateContent") ?? true }
            .map { $0.name.replacingOccurrences(of: "models/", with: "") }
        let ids = gemini + (list.data ?? []).map(\.id)
        return ids.filter(provider.isTextModel)
    }
}

/// Google: `{"models":[{"name":"models/gemini-…","supportedGenerationMethods":[…]}]}`.
/// OpenAI: `{"data":[{"id":"gpt-…"}]}`.
private nonisolated struct ModelList: Decodable, Sendable {
    nonisolated struct GeminiModel: Decodable, Sendable {
        let name: String
        let supportedGenerationMethods: [String]?
    }
    nonisolated struct OpenAIModel: Decodable, Sendable { let id: String }
    let models: [GeminiModel]?
    let data: [OpenAIModel]?
}

/// Turns a provider's error answer into an `OwnKeyError`.
nonisolated enum OwnKeyProviderErrors {

    static func error(for provider: AIProvider, status: Int, body: Data, model: String?) -> OwnKeyError {
        let text = String(data: body, encoding: .utf8) ?? ""
        switch status {
        case 400 where text.contains("API_KEY_INVALID"), 401:
            return .rejected(provider)
        case 403:
            return .notAllowed(provider)
        case 404:
            return model.map { .modelUnavailable(provider, model: $0) } ?? .unexpected(provider, status: status)
        case 429:
            // OpenAI uses 429 both for "slow down" and for "no credit left".
            return text.contains("insufficient_quota") ? .noCredit(provider) : .rateLimited(provider)
        default:
            if let model, text.contains("model_not_found") { return .modelUnavailable(provider, model: model) }
            return .unexpected(provider, status: status)
        }
    }
}
