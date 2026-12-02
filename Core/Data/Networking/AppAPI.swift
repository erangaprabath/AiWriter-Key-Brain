//
//  AppAPI.swift
//  AiWriter — Core/Data/Networking
//
//  Backend settings. One endpoint handles every supported action; the action
//  is chosen via the `type` field in the request body.
//
//  The endpoint isn't hard-coded: it comes from the remote config on the
//  website (see RemoteConfig.swift), so the server can move without an
//  App Store update.
//

import Foundation

enum AppAPI {

    /// The keyboard/writing API endpoint, from the remote config.
    static var url: URL { RemoteConfigStore.shared.current.ai.endpoint }

    /// Optional bearer token (none required for this endpoint).
    static let apiKey = ""

    /// Request timeout (seconds), from the remote config.
    static var timeout: TimeInterval { RemoteConfigStore.shared.current.aiTimeout }

    /// Always true: there is a built-in fallback until a config is downloaded.
    static var isConfigured: Bool { true }
}
