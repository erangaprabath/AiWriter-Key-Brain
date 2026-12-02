//
//  APIClient.swift
//  AiWriter — Core/Data/Networking
//
//  Thin, reusable JSON-over-HTTP client built on URLSession. No third-party
//  dependencies. RemoteRefineService uses this; add more endpoints the same way.
//

import Foundation

/// Abstraction over URLSession so the client is unit-testable.
protocol HTTPSession: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: HTTPSession {}

struct APIClient: Sendable {

    private let session: HTTPSession

    init(session: HTTPSession = URLSession(configuration: .ephemeral)) {
        self.session = session
    }

    /// Send `body` as JSON to `url` and decode the JSON response as `Response`.
    func send<Body: Encodable & Sendable, Response: Decodable>(
        _ body: Body,
        to url: URL,
        method: HTTPMethod = .post,
        headers: [String: String] = [:],
        timeout: TimeInterval = 20,
        as responseType: Response.Type = Response.self
    ) async throws -> Response {

        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        for (key, value) in headers {
            request.setValue(value, forHTTPHeaderField: key)
        }

        do {
            request.httpBody = try JSONEncoder().encode(body)
        } catch {
            throw APIError.encodingFailed(error)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            throw APIError.transport(error)
        }

        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200..<300).contains(http.statusCode) else {
            let bodyText = String(data: data, encoding: .utf8)
            throw APIError.server(status: http.statusCode, body: bodyText)
        }

        do {
            return try JSONDecoder().decode(Response.self, from: data)
        } catch {
            throw APIError.decodingFailed(error)
        }
    }
}
