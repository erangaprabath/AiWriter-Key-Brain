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

    /// What went wrong and what to do, in plain words. Status codes and
    /// server text stay out of it (they go in `supportCode`, for support).
    var errorDescription: String? {
        switch self {
        case .notConfigured:
            return String(localized: "This tool isn't on Key Brain AI yet. Add your own AI key in Settings to use it.")
        case .emptyInput:
            return String(localized: "Type or paste some text first.")
        case .transport(let error):
            switch (error as? URLError)?.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
                return String(localized: "You're offline. Check your connection, then try again.")
            case .timedOut:
                return String(localized: "Key Brain AI took too long to answer. Try again.")
            default:
                return String(localized: "Couldn't reach Key Brain AI. Check your connection, then try again.")
            }
        case .server(let status, _):
            if isRateLimited {
                return String(localized: "Key Brain AI is busy right now. Wait a minute, then try again.")
            }
            switch status {
            case 413:
                return String(localized: "That text is too long for one go. Try a shorter part.")
            case 401, 403:
                return String(localized: "Key Brain AI couldn't confirm your access. Try again. If it keeps happening, contact support.")
            default:
                return String(localized: "Key Brain AI is having trouble right now. Try again in a moment.")
            }
        case .invalidURL, .encodingFailed, .invalidResponse, .decodingFailed:
            return String(localized: "Key Brain AI sent an answer we couldn't read. Try again. If it keeps happening, contact support.")
        }
    }

    /// A short line for the keyboard, where space is tight.
    var shortMessage: String {
        switch self {
        case .notConfigured:
            return String(localized: "Needs your own AI key.")
        case .emptyInput:
            return String(localized: "Type some text first.")
        case .transport(let error):
            switch (error as? URLError)?.code {
            case .notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff:
                return String(localized: "You're offline.")
            case .timedOut:
                return String(localized: "Took too long. Try again.")
            default:
                return String(localized: "Couldn't reach Key Brain AI.")
            }
        case .server(let status, _):
            if isRateLimited { return String(localized: "Busy right now. Try again soon.") }
            switch status {
            case 413: return String(localized: "Text too long. Try a shorter part.")
            default: return String(localized: "Key Brain AI had a problem. Try again.")
            }
        case .invalidURL, .encodingFailed, .invalidResponse, .decodingFailed:
            return String(localized: "Key Brain AI had a problem. Try again.")
        }
    }

    /// Too many requests: a 429, or the server's 500 that passes on its AI
    /// provider's "RESOURCE_EXHAUSTED" quota error.
    var isRateLimited: Bool {
        guard case .server(let status, let body) = self else { return false }
        if status == 429 { return true }
        guard let body else { return false }
        return body.contains("RESOURCE_EXHAUSTED") || body.contains("429")
    }

    /// Fixed by the user (text missing, no connection), not by support.
    var isOnTheUsersSide: Bool {
        switch self {
        case .emptyInput, .server(status: 413, _):
            return true
        case .transport(let error):
            return [.notConnectedToInternet, .networkConnectionLost, .dataNotAllowed, .internationalRoamingOff]
                .contains((error as? URLError)?.code)
        default:
            return false
        }
    }

    /// The technical detail for the Contact support email (never shown on screen).
    var supportCode: String {
        switch self {
        case .notConfigured: return "notConfigured"
        case .invalidURL: return "invalidURL"
        case .encodingFailed(let error): return "encodingFailed: \(error)"
        case .transport(let error): return "transport: URLError \((error as? URLError)?.code.rawValue ?? (error as NSError).code)"
        case .invalidResponse: return "invalidResponse"
        case .server(let status, let body): return "server \(status): \((body ?? "").prefix(200))"
        case .decodingFailed: return "decodingFailed"
        case .emptyInput: return "emptyInput"
        }
    }
}
