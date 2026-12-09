//
//  OwnKeyRefineService.swift
//  AiWriter — Core/Data/Remote
//
//  Runs an AI tool on the user's own key: the text goes straight from the
//  device to Google (Gemini generateContent) or OpenAI (Responses API),
//  whichever the user chose, with the model they picked for it.
//  Key Brain's own AI service is never called from here.
//

import Foundation

struct OwnKeyRefineService: AIRefineService {

    private let session: HTTPSession
    private let store: OwnKeyStoring
    private let settings: AppSettingsStore
    private let timeout: TimeInterval

    init(session: HTTPSession = URLSession(configuration: .ephemeral),
         store: OwnKeyStoring? = nil,
         settings: AppSettingsStore? = nil,
         timeout: TimeInterval = 40) {
        self.session = session
        self.store = store ?? KeychainOwnKeyStore()
        self.settings = settings ?? .shared
        self.timeout = timeout
    }

    func refine(_ text: String, mode: RefineMode, targetLanguage: String?, source: String?) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw APIError.emptyInput }

        guard let provider = OwnKeyRouting.activeProvider(store: store, settings: settings) else {
            throw OwnKeyError.missingKey
        }
        // How they usually type (from onboarding) helps the model read romanized text.
        let source = source ?? settings.userProfile.typing.flatMap(Self.typingHint)
        let instructions = RefinePrompts.instructions(for: mode, targetLanguage: targetLanguage, source: source)
        let result = try await run(provider, text: trimmed, instructions: instructions)
        return Self.matchingEnding(try await translatedAgainIfNeeded(result, mode: mode, provider: provider,
                                                                     text: trimmed, instructions: instructions),
                                   input: trimmed, mode: mode)
    }

    private func translatedAgainIfNeeded(_ result: String, mode: RefineMode, provider: AIProvider,
                                         text trimmed: String, instructions: String) async throws -> String {
        // "To English" must translate. Same words back usually means romanized
        // words (e.g. "mata heta enna bae") were only respelled: ask once more.
        // (Religious phrases such as "Allahu Akbar" are meant to stay as typed.)
        // Words left in Sinhala, Chinese… ("මං just got home"): same, ask once more,
        // then drop a stray word or two if the model still leaves them.
        guard mode == .transliterate,
              Self.sameWords(result, trimmed) || Self.hasOtherScript(result) else { return result }
        let again = try await run(provider, text: trimmed, instructions: instructions + RefinePrompts.translateAgainNote)
        return Self.droppingStrayScriptWords(again)
    }

    /// Letters outside the Latin script (Sinhala, Tamil, Chinese, Arabic…).
    static func isOtherScript(_ scalar: Unicode.Scalar) -> Bool {
        scalar.properties.isAlphabetic && scalar.value > 0x024F && !(0x1E00...0x1EFF).contains(scalar.value)
    }

    static func hasOtherScript(_ text: String) -> Bool {
        text.unicodeScalars.contains(where: isOtherScript)
    }

    /// "මං just got home" → "just got home": only when one or two words are
    /// left in another script and the rest is a real English sentence.
    static func droppingStrayScriptWords(_ text: String) -> String {
        let words = text.split(separator: " ", omittingEmptySubsequences: false)
        let stray = words.filter { $0.unicodeScalars.contains(where: isOtherScript) }
        guard !stray.isEmpty, stray.count <= 2, words.count - stray.count >= 2 else { return text }
        return words.filter { !$0.unicodeScalars.contains(where: isOtherScript) }.joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
    }

    /// Texters don't end a message with a full stop. When the writer didn't,
    /// a one-line casual result doesn't either ("can't make it tmrw bro.").
    static func matchingEnding(_ result: String, input: String, mode: RefineMode) -> String {
        guard RefinePrompts.usesChatStyle(mode), !input.hasSuffix("."), !result.contains("\n"),
              result.hasSuffix("."), !result.hasSuffix(".."), result.count <= 160 else { return result }
        return String(result.dropLast())
    }

    /// Letters only, lowercased: "Allahu Akbar!" and "allahu akbar" match.
    static func sameWords(_ a: String, _ b: String) -> Bool {
        func letters(_ s: String) -> String {
            String(String.UnicodeScalarView(s.lowercased().unicodeScalars.filter(CharacterSet.letters.contains)))
        }
        return letters(a) == letters(b)
    }

    /// "Sinhala typed in English letters (Singlish)", for the prompt.
    static func typingHint(_ typing: TypingLanguage) -> String? {
        switch typing {
        case .english: return nil
        case .spanish: return "Spanish"
        case .french: return "French"
        default:
            let language = Locale(identifier: "en").localizedString(forLanguageCode: typing.languageCode) ?? typing.languageCode
            return "\(language) typed in English letters (\(typing.mixName))"
        }
    }

    // MARK: - Reply suggestions

    func suggestReplies(to message: String, draft: String?) async throws -> [String] {
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { throw ReplyError.noMessage }
        guard let provider = OwnKeyRouting.activeProvider(store: store, settings: settings) else {
            throw OwnKeyError.missingKey
        }
        let hasDraft = !(draft ?? "").trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        let answer = try await run(provider,
                                   text: ReplyFormat.input(message: message, draft: draft),
                                   instructions: RefinePrompts.replyInstructions(hasDraft: hasDraft))
        let replies = ReplyFormat.parse(answer)
        guard !replies.isEmpty else { throw ReplyError.noReplies }
        return replies
    }

    // MARK: - Model check

    /// Sends a tiny request ("Reply with OK") to see whether `model` works
    /// with this key. Costs a few tokens. Throws the provider's error if not.
    func checkModel(_ model: String, provider: AIProvider, key: String) async throws {
        let instructions = "Reply with the word OK and nothing else."
        do {
            _ = try await send(provider, key: key, model: model, text: "Say OK.",
                               instructions: instructions, lowEffort: true)
        } catch OwnKeyError.unexpected(_, status: 400) {
            _ = try await send(provider, key: key, model: model, text: "Say OK.",
                               instructions: instructions, lowEffort: false)
        }
    }

    // MARK: - One provider

    private func run(_ provider: AIProvider, text: String, instructions: String) async throws -> String {
        guard let saved = try store.savedKey(for: provider) else { throw OwnKeyError.missingKey }
        let model = OwnKeyRouting.model(for: provider, settings: settings)

        do {
            return try await send(provider, key: saved.key, model: model, text: text,
                                  instructions: instructions, lowEffort: true)
        } catch OwnKeyError.unexpected(_, status: 400) {
            // Some models don't take the "think less" option; ask again without it.
            return try await send(provider, key: saved.key, model: model, text: text,
                                  instructions: instructions, lowEffort: false)
        }
    }

    private func send(_ provider: AIProvider, key: String, model: String, text: String,
                      instructions: String, lowEffort: Bool) async throws -> String {
        var request = URLRequest(url: provider.generateURL(model: model),
                                 cachePolicy: .reloadIgnoringLocalCacheData,
                                 timeoutInterval: timeout)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        provider.authorize(&request, key: key)
        request.httpBody = try JSONSerialization.data(
            withJSONObject: Self.body(for: provider, model: model, text: text,
                                      instructions: instructions, lowEffort: lowEffort)
        )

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
            throw OwnKeyProviderErrors.error(for: provider, status: status, body: data, model: model)
        }

        let decoded = try? JSONDecoder().decode(ProviderReply.self, from: data)
        if let usage = decoded?.usage(for: provider) {
            OwnKeyUsageStore.record(provider, input: usage.input, output: usage.output)
        }
        let reply = decoded?.text(for: provider) ?? ""
        let result = Self.cleanReply(reply, input: text)
        guard !result.isEmpty else { throw OwnKeyError.emptyReply(provider) }
        return result
    }

    /// Models sometimes wrap the answer in a code block or in quotation marks
    /// even when asked not to. Removes those (unless the user's own text was
    /// quoted), so only the text itself goes into the field.
    static func cleanReply(_ reply: String, input: String) -> String {
        var text = reply.trimmingCharacters(in: .whitespacesAndNewlines)

        if text.hasPrefix("```"), text.hasSuffix("```"), text.count > 6 {
            var lines = text.components(separatedBy: "\n")
            lines.removeFirst()                       // ``` or ```text
            if lines.last?.trimmingCharacters(in: .whitespaces) == "```" { lines.removeLast() }
            text = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let input = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let pairs: [(Character, Character)] = [("\"", "\""), ("\u{201C}", "\u{201D}"), ("'", "'")]
        for (open, close) in pairs where text.count > 2 && text.first == open && text.last == close
            && input.first != open {
            let inner = text.dropFirst().dropLast()
            // Only a single wrapped string, not text that merely starts and ends with quotes.
            if !inner.contains(open) && !inner.contains(close) {
                text = String(inner).trimmingCharacters(in: .whitespacesAndNewlines)
            }
            break
        }
        return removingDashes(text, input: input)
    }

    /// Em dashes (and spaced en dashes) are the clearest sign of AI-written
    /// text, and models still use them when told not to. Turns them into a
    /// comma, unless the user wrote one themselves. Number ranges ("2–3") stay.
    static func removingDashes(_ text: String, input: String) -> String {
        guard !input.contains("—"), !input.contains(" – ") else { return text }
        var result = text.replacingOccurrences(of: #"\s*—\s*"#, with: ", ", options: .regularExpression)
        result = result.replacingOccurrences(of: #"\s+–\s+"#, with: ", ", options: .regularExpression)
        // ", ." / ", ," / ", " at a line end left by a dash next to punctuation.
        result = result.replacingOccurrences(of: #", ([.,!?;:])"#, with: "$1", options: .regularExpression)
        result = result.replacingOccurrences(of: #",[ \t]*$"#, with: "", options: [.regularExpression])
        return result
    }

    /// The request body. `lowEffort` asks the model to think less, which keeps
    /// a keyboard tool fast. For OpenAI, `store: false` asks it not to keep the
    /// request and reply for later retrieval. (Gemini's generateContent keeps
    /// nothing for retrieval; the model is named in the URL.)
    static func body(for provider: AIProvider, model: String, text: String,
                     instructions: String, lowEffort: Bool) -> [String: Any] {
        switch provider {
        case .gemini:
            var body: [String: Any] = [
                "system_instruction": ["parts": [["text": instructions]]],
                "contents": [["role": "user", "parts": [["text": text]]]]
            ]
            if lowEffort { body["generationConfig"] = ["thinkingConfig": ["thinkingLevel": "low"]] }
            return body
        case .openAI:
            var body: [String: Any] = [
                "model": model,
                "instructions": instructions,
                "input": text,
                "store": false
            ]
            if lowEffort { body["reasoning"] = ["effort": "low"] }
            return body
        }
    }
}

/// Reads the reply text from either provider.
///
/// Gemini: `{"candidates":[{"content":{"parts":[{"text":"…"}]},"finishReason":"STOP"}]}`
/// OpenAI: `{"output":[{"type":"message","content":[{"type":"output_text","text":"…"}]}]}`
/// Both can hold other items too (thoughts, reasoning), which are skipped.
private nonisolated struct ProviderReply: Decodable, Sendable {

    nonisolated struct Part: Decodable, Sendable {
        let type: String?
        let text: String?
        /// Gemini marks thinking parts with `"thought": true`.
        let thought: Bool?
    }

    nonisolated struct Candidate: Decodable, Sendable {
        nonisolated struct Content: Decodable, Sendable {
            let parts: [Part]?
        }
        let content: Content?
    }

    nonisolated struct Item: Decodable, Sendable {
        let type: String?
        let content: [Part]

        private enum CodingKeys: String, CodingKey { case type, content }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            type = try? container.decode(String.self, forKey: .type)
            // Items that aren't text (thoughts, tool calls) may have no usable content.
            content = (try? container.decode([Part].self, forKey: .content)) ?? []
        }
    }

    let candidates: [Candidate]?
    let output: [Item]?

    /// Gemini: `"usageMetadata": {"promptTokenCount", "totalTokenCount", …}`.
    nonisolated struct GeminiUsage: Decodable, Sendable {
        let promptTokenCount: Int?
        let totalTokenCount: Int?
    }
    /// OpenAI: `"usage": {"input_tokens", "output_tokens", "total_tokens"}`.
    nonisolated struct OpenAIUsage: Decodable, Sendable {
        let input_tokens: Int?
        let output_tokens: Int?
        let total_tokens: Int?
    }
    let usageMetadata: GeminiUsage?
    let usage: OpenAIUsage?

    /// Tokens in and out (output includes any thinking/reasoning tokens,
    /// which are billed too), when the reply says.
    func usage(for provider: AIProvider) -> (input: Int, output: Int)? {
        switch provider {
        case .gemini:
            guard let meta = usageMetadata, let total = meta.totalTokenCount else { return nil }
            let input = meta.promptTokenCount ?? 0
            return (input, total - input)
        case .openAI:
            guard let usage else { return nil }
            let input = usage.input_tokens ?? 0
            let output = usage.total_tokens.map { $0 - input } ?? usage.output_tokens ?? 0
            return (input, output)
        }
    }

    func text(for provider: AIProvider) -> String {
        switch provider {
        case .gemini:
            // The first answer; a blocked reply has no candidates or no parts.
            return (candidates?.first?.content?.parts ?? [])
                .filter { $0.thought != true }
                .compactMap(\.text)
                .joined()
        case .openAI:
            return join(output, itemType: "message", partType: "output_text")
        }
    }

    private func join(_ items: [Item]?, itemType: String, partType: String) -> String {
        (items ?? [])
            .filter { $0.type == itemType }
            .flatMap(\.content)
            .filter { $0.type == partType }
            .compactMap(\.text)
            .joined()
    }
}
