//
//  RemoteConfig.swift
//  AiWriter — Core/Data/Config
//
//  Settings that can change without an App Store update. They live in a JSON
//  file on the KIVO website (Website/config/app.json, served at
//  https://key-brain.vercel.app/config/app.json). To move the AI server, edit
//  that file and redeploy the website; apps and keyboards pick it up.
//
//  Which config is used:
//  1. The last one downloaded, saved in the App Group so the keyboard sees
//     what the app fetched (and the other way round).
//  2. Otherwise the built-in fallback below (first launch, offline).
//
//  When it is downloaded:
//  • when the app becomes active, and when the keyboard appears with Full
//    Access, if the saved copy is more than an hour old;
//  • straight away when an AI request fails, so a dead server is replaced
//    on the next try (see RemoteRefineService).
//

import Foundation

// MARK: - Model

/// The downloaded config. Unknown keys are ignored, so new settings can be
/// added to the file without breaking older app versions.
nonisolated struct RemoteConfig: Codable, Equatable, Sendable {

    nonisolated struct AI: Codable, Equatable, Sendable {
        /// The endpoint the app and keyboard send AI requests to.
        let endpoint: URL
        /// Request timeout in seconds. Optional.
        let timeoutSeconds: TimeInterval?
    }

    /// Settings for "bring your own key". Optional, so older files still load.
    nonisolated struct OwnKey: Codable, Equatable, Sendable {
        /// Recommended models per provider ("gemini", "openai"), best first.
        /// Change these when a provider retires or renames a model.
        let models: [String: [String]]?
    }

    /// Switches for server features. Optional, so older files still load.
    nonisolated struct Features: Codable, Equatable, Sendable {
        /// KIVO's server answers the "Reply" type (reply suggestions).
        /// Turn on once the server supports it; until then reply suggestions
        /// need the user's own Gemini or ChatGPT key.
        let serverReplies: Bool?
        /// KIVO's server answers the "Simplify" type. Until then Simplify
        /// uses its "Summarize" type, the closest it has (a plain, short version).
        let serverSimplify: Bool?
        /// KIVO's server answers the "Translate" type (with
        /// `target_language`). Until then translating needs the user's own key.
        let serverTranslate: Bool?
        /// KIVO's server answers the "Compose" type (with `situation`).
        /// Until then "Write for a situation" needs the user's own key.
        let serverCompose: Bool?
    }

    /// The AI instructions used with the user's own Gemini or ChatGPT key,
    /// so they can be tuned without an App Store update. Optional, and so is
    /// every field: whatever is missing uses the text built into the app
    /// (RefinePrompts). KIVO's own AI keeps its instructions on its server.
    nonisolated struct Prompts: Codable, Equatable, Sendable {
        /// Sound like a person, not an AI (every tool but Fix grammar).
        let humanStyle: String?
        /// Chat, dating and work style (tools whose result can be a text).
        let chatStyle: String?
        /// Fix grammar's rule about short forms (btw, lol).
        let keepShortForms: String?
        /// Sent again when To English came back untranslated.
        let translateAgainNote: String?
        /// "Write the result in English…" (every tool but Translate).
        let englishRule: String?
        /// A tool's task by its id ("transliterate", "improve", "flirty"…).
        /// Placeholders: {hint} (transliterate: how the writer usually types),
        /// {language} (translate), {situation} (compose).
        let tasks: [String: String]?
        /// To English's full instructions (replaces tasks.transliterate and
        /// the style texts for it). Placeholders: {hint}, {words}, {spelling}.
        let toEnglish: String?
        /// Added at the end of every instruction, reply suggestions too.
        let extraRules: String?
    }

    let ai: AI
    let ownKey: OwnKey?
    let features: Features?
    let prompts: Prompts?

    var serverSupportsReplies: Bool { features?.serverReplies == true }
    var serverSupportsSimplify: Bool { features?.serverSimplify == true }
    var serverSupportsTranslate: Bool { features?.serverTranslate == true }
    var serverSupportsCompose: Bool { features?.serverCompose == true }

    /// The recommended models for a provider, when the file lists any.
    func ownKeyModels(for provider: AIProvider) -> [String]? {
        guard let models = ownKey?.models?[provider.rawValue], !models.isEmpty else { return nil }
        return models
    }

    /// Timeout kept within a sensible range, whatever the file says.
    var aiTimeout: TimeInterval { min(max(ai.timeoutSeconds ?? 45, 5), 120) }

    /// Only https endpoints are accepted, so a typo in the file can't send
    /// people's text unencrypted or to a malformed address.
    var isUsable: Bool {
        ai.endpoint.scheme?.lowercased() == "https" && !(ai.endpoint.host ?? "").isEmpty
    }

    /// Used until a config has been downloaded once. Keep it pointing at a
    /// working server, but change the live address in the website file.
    static let fallback = RemoteConfig(
        ai: AI(
            endpoint: URL(string: "https://keyboardapp-gvgch8ebethdaubq.southeastasia-01.azurewebsites.net/api/key_board_call")!,
            timeoutSeconds: 45
        ),
        ownKey: nil,
        features: nil,
        prompts: nil
    )
}

// MARK: - Store

final class RemoteConfigStore {

    static let shared = RemoteConfigStore()

    /// The one address that stays in the app. Everything else comes from here.
    static let sourceURL = URL(string: "https://key-brain.vercel.app/config/app.json")!

    /// How old the saved config may get before it is downloaded again.
    static let maxAge: TimeInterval = 60 * 60

    /// After a failed download, wait this long before trying again on the
    /// next app/keyboard appearance (an AI request failure still retries).
    private static let retryDelay: TimeInterval = 60

    private enum Key {
        static let config = "remoteConfig.data"
        static let fetchedAt = "remoteConfig.fetchedAt"
    }

    private let defaults: UserDefaults
    private let session: HTTPSession
    private var refreshTask: Task<Bool, Never>?
    private var lastAttempt: Date?

    init(defaults: UserDefaults = AppGroup.defaults,
         session: HTTPSession = URLSession(configuration: .ephemeral)) {
        self.defaults = defaults
        self.session = session
    }

    /// The config in use now: the last one downloaded, else the fallback.
    var current: RemoteConfig {
        guard let data = defaults.data(forKey: Key.config),
              let config = try? JSONDecoder().decode(RemoteConfig.self, from: data),
              config.isUsable else { return .fallback }
        return config
    }

    /// True when nothing has been downloaded yet or the copy is over `maxAge`.
    var isStale: Bool {
        guard let fetchedAt = defaults.object(forKey: Key.fetchedAt) as? Date else { return true }
        return Date().timeIntervalSince(fetchedAt) > Self.maxAge
    }

    /// Downloads in the background if the saved copy is old. Cheap to call often.
    func refreshIfStale() {
        guard isStale else { return }
        if let lastAttempt, Date().timeIntervalSince(lastAttempt) < Self.retryDelay { return }
        Task { await refresh() }
    }

    /// Downloads the config now. Returns true when the AI endpoint changed.
    /// Calls made while a download is running share its result.
    @discardableResult
    func refresh() async -> Bool {
        if let refreshTask { return await refreshTask.value }
        let task = Task { await download() }
        refreshTask = task
        let changed = await task.value
        refreshTask = nil
        return changed
    }

    private func download() async -> Bool {
        lastAttempt = Date()
        var request = URLRequest(url: Self.sourceURL,
                                 cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: 10)
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (data, response) = try await session.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return false }
            let config = try JSONDecoder().decode(RemoteConfig.self, from: data)
            guard config.isUsable else { return false }

            let previous = current
            defaults.set(try JSONEncoder().encode(config), forKey: Key.config)
            defaults.set(Date(), forKey: Key.fetchedAt)
            return previous.ai.endpoint != config.ai.endpoint
        } catch {
            // Offline or a bad file: keep using the saved copy or the fallback.
            return false
        }
    }
}
