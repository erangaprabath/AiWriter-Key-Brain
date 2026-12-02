//
//  APIError.swift
//  AiWriter — Core/Data/Networking
//

import Foundation

enum APIError: LocalizedError, Sendable {
    case notConfigured
    case invalidURL
    case encodingFailed(Error)
    case transport(Error)
    case invalidResponse
    case server(status: Int, body: String?)
    case decodingFailed(Error)
    case emptyInput

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return String(localized: "No API endpoint configured. Add one in Settings, or use the built-in demo model.")
        case .invalidURL:
            return String(localized: "The configured API URL is not valid.")
        case .encodingFailed:
            return String(localized: "Could not encode the request.")
        case .transport(let error):
            return String(localized: "Network error: \(error.localizedDescription)",
                          comment: "%@ is the system's description of the network error")
        case .invalidResponse:
            return String(localized: "The server returned an unexpected response.")
        case .server(let status, let body):
            if let body, !body.isEmpty {
                return String(localized: "Server error \(status): \(body)",
                              comment: "The number is an HTTP status code; %@ is the server's own message (not translated)")
            }
            return String(localized: "Server error \(status).", comment: "The number is an HTTP status code")
        case .decodingFailed:
            return String(localized: "Could not read the server response.")
        case .emptyInput:
            return String(localized: "There is no text to refine.")
        }
    }
}
