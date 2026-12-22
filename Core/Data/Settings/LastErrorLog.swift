//
//  LastErrorLog.swift
//  AiWriter — Core/Data/Settings
//
//  The last AI tool failure, in the app or the keyboard, kept so "Contact
//  support" can include it. Only the tool, where it ran, when, and the error
//  itself are kept: never the user's text.
//

import Foundation

nonisolated struct LastError: Codable, Equatable, Sendable {
    let date: Date
    /// The tool, e.g. "improve" or "replies".
    let tool: String
    /// "App" or "Keyboard".
    let place: String
    /// The error type and code, e.g. "URLError -1009".
    let code: String
    let message: String
}

nonisolated enum LastErrorLog {

    private static let key = "support.lastError"

    static func record(_ error: Error, tool: String) {
        if error is CancellationError { return }
        let ns = error as NSError
        if ns.domain == NSURLErrorDomain, ns.code == NSURLErrorCancelled { return }
        let entry = LastError(
            date: Date(),
            tool: tool,
            place: Bundle.main.bundlePath.hasSuffix(".appex") ? "Keyboard" : "App",
            // The status code and server text, which the message on screen leaves out.
            code: (error as? APIError).map { "APIError \($0.supportCode)" }
                ?? "\(String(describing: type(of: error))) \(ns.domain) \(ns.code)",
            message: String(error.localizedDescription.prefix(300))
        )
        AppGroup.defaults.set(try? JSONEncoder().encode(entry), forKey: key)
    }

    static var last: LastError? {
        guard let data = AppGroup.defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(LastError.self, from: data)
    }
}
