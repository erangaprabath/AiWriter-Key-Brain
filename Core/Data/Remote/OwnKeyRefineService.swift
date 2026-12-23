//
//  OwnKeyRefineService.swift
//  AiWriter — Core/Data/Remote
//
//  Runs an AI tool on the user's own key: the text goes straight from the
//  device to Google (Gemini generateContent) or OpenAI (Responses API),
//  whichever the user chose, with the model they picked for it.
//  KIVO's own AI service is never called from here. If the provider
//  is busy (503 overloaded…), another model or the user's other key is tried.
//

import Foundation
import NaturalLanguage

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
        return Self.matchingEnding(try await translatedAgainIfNeeded(result, mode: mode, targetLanguage: targetLanguage,
                                                                     provider: provider,
                                                                     text: trimmed, instructions: instructions),
                                   input: trimmed, mode: mode)
    }

    private func translatedAgainIfNeeded(_ result: String, mode: RefineMode, targetLanguage: String?,
                                         provider: AIProvider, text trimmed: String,
                                         instructions: String) async throws -> String {
        // "To English" must translate. Same words back usually means romanized
        // words (e.g. "mata heta enna bae") were only respelled: ask once more.
        // (Religious phrases such as "Allahu Akbar" are meant to stay as typed.)
        // Words left in Sinhala, Chinese… ("මං just got home"): same, ask once more,
        // then drop a stray word or two if the model still leaves them.
        // Translate gets one more try when the answer is in the wrong language:
        // the wrong script (Sinhala when Hindi was asked, Hinglish when Hindi
        // was…), the text back unchanged ("mata heta enna bæ" → Spanish), or
        // clearly another language with the same letters (Spanish for Portuguese).
        if mode == .translate, let code = targetLanguage,
           !Self.isWritten(in: code, result)
            || (code != "en" && Self.sameWords(result, trimmed) && !Self.hasOtherScript(trimmed))
            || Self.isClearlyOtherLatinLanguage(result, than: code) {
            let again = try await run(provider, text: trimmed,
                                      instructions: instructions + RefinePrompts.translateTargetNote(code))
            return again
        }
        guard mode == .transliterate,
              Self.sameWords(result, trimmed) || Self.hasOtherScript(result) else { return result }
        let again = try await run(provider, text: trimmed, instructions: instructions + RefinePrompts.translateAgainNote)
        return Self.droppingStrayScriptWords(again)
    }

    /// Whether most letters of `text` are in the usual script of the language
    /// `code` ("si" → Sinhala letters, "es" → Latin letters…). Names, brands
    /// and links in Latin letters are fine as long as they aren't most of it.
    /// Languages sharing a script (Spanish/Portuguese) can't be told apart here.
    static func isWritten(in code: String, _ text: String) -> Bool {
        let letters = text.unicodeScalars.filter { $0.properties.isAlphabetic }
        guard letters.count >= 4 else { return true }
        let inScript = letters.filter { isScript(of: code, $0) }.count
        return Double(inScript) / Double(letters.count) >= 0.5
    }

    /// For languages written in Latin letters: whether Apple's language
    /// detector is sure the text is some other language (Spanish when
    /// Portuguese was asked). Short texts and close pairs (Malay/Indonesian,
    /// the Scandinavian languages) aren't judged.
    static func isClearlyOtherLatinLanguage(_ text: String, than code: String) -> Bool {
        let latin: Set<String> = ["en", "es", "fr", "de", "it", "pt", "nl", "vi", "tr", "pl", "fi"]
        guard latin.contains(code), text.split(separator: " ").count >= 5 else { return false }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(text)
        guard let (language, probability) = recognizer.languageHypotheses(withMaximum: 1).first,
              probability >= 0.9 else { return false }
        let detected = language.rawValue.split(separator: "-").first.map(String.init) ?? language.rawValue
        return detected != code && latin.contains(detected)
    }

    private static func isScript(of code: String, _ scalar: Unicode.Scalar) -> Bool {
        let v = scalar.value
        func any(_ ranges: ClosedRange<UInt32>...) -> Bool { ranges.contains { $0.contains(v) } }
        let cjk = any(0x4E00...0x9FFF, 0x3400...0x4DBF, 0xF900...0xFAFF)
        switch code {
        case "ar", "fa", "ur": return any(0x0600...0x06FF, 0x0750...0x077F, 0x08A0...0x08FF, 0xFB50...0xFDFF, 0xFE70...0xFEFF)
        case "he": return any(0x0590...0x05FF, 0xFB1D...0xFB4F)
        case "ru", "uk": return any(0x0400...0x04FF, 0x0500...0x052F)
        case "el": return any(0x0370...0x03FF, 0x1F00...0x1FFF)
        case "hi", "ne": return any(0x0900...0x097F, 0xA8E0...0xA8FF)
        case "bn": return any(0x0980...0x09FF)
        case "ta": return any(0x0B80...0x0BFF)
        case "ml": return any(0x0D00...0x0D7F)
        case "si": return any(0x0D80...0x0DFF)
        case "th": return any(0x0E00...0x0E7F)
        case "ko": return any(0xAC00...0xD7AF, 0x1100...0x11FF, 0x3130...0x318F)
        case "ja": return any(0x3040...0x30FF, 0x31F0...0x31FF) || cjk
        case "zh": return cjk
        default:   return !isOtherScript(scalar)   // Latin-script languages
        }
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
        // A question the writer marked with "?" stays marked.
        if mode == .transliterate, input.hasSuffix("?"), let last = result.last, last.isLetter || last.isNumber {
            return result + "?"
        }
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

    /// Runs on the chosen key and model. When the provider is down or busy
    /// for a moment (503 "overloaded", 500, 429…), it doesn't give up:
    /// 1. it tries another recommended model on the same key (Google's
    ///    overload and free-tier limits are per model);
    /// 2. then the user's other saved key, if they added one (Gemini ⇄ ChatGPT).
    /// KIVO AI isn't called here: if everything fails, the first error is
    /// thrown and RoutingRefineService tries KIVO AI as the last step.
    private func run(_ provider: AIProvider, text: String, instructions: String) async throws -> String {
        let model = OwnKeyRouting.model(for: provider, settings: settings)
        do {
            return try await run(provider, model: model, text: text, instructions: instructions)
        } catch let first as OwnKeyError where first.isTemporary || first == .noCredit(provider) {
            if first.isTemporary, let backup = backupModel(for: provider, besides: model),
               let result = try? await run(provider, model: backup, text: text, instructions: instructions) {
                return result
            }
            for other in AIProvider.allCases where other != provider {
                guard ((try? store.savedKey(for: other)) ?? nil) != nil else { continue }
                if let result = try? await run(other, model: OwnKeyRouting.model(for: other, settings: settings),
                                                text: text, instructions: instructions) {
                    if first == .noCredit(provider) { OwnKeyNotice.record(.ranOnOtherKey(outOfCredit: provider, used: other)) }
                    return result
                }
            }
            if Task.isCancelled { throw CancellationError() }
            throw first
        }
    }

    /// The best other recommended model this key can use, for when the chosen one is busy.
    private func backupModel(for provider: AIProvider, besides model: String) -> String? {
        let usable = OwnKeyRouting.usableModels(for: provider, settings: settings)
        return OwnKeyRouting.preferredModels(for: provider)
            .first { $0 != model && (usable.isEmpty || usable.contains($0)) }
    }

    private func run(_ provider: AIProvider, model: String, text: String, instructions: String) async throws -> String {
        guard let saved = try store.savedKey(for: provider) else { throw OwnKeyError.missingKey }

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

/// Something the user should know about a request that still worked, e.g.
/// "Your Google credit has run out, so ChatGPT did this." The screen that ran
/// the tool takes it right after the result and shows it next to it.
nonisolated enum OwnKeyNotice: Equatable, Sendable {
    case ranOnOtherKey(outOfCredit: AIProvider, used: AIProvider)

    var message: String {
        switch self {
        case .ranOnOtherKey(let empty, let used):
            return String(localized: "Your \(empty.company) credit has run out, so your \(used.shortName) key did this. Add credit in \(empty.keyPageName).",
                          comment: "First %@ is Google or OpenAI; second %@ is ChatGPT or Gemini; third %@ is Google AI Studio or OpenAI Platform")
        }
    }

    private static let lock = NSLock()
    nonisolated(unsafe) private static var pending: OwnKeyNotice?

    static func record(_ notice: OwnKeyNotice) {
        lock.lock(); defer { lock.unlock() }
        pending = notice
    }

    /// The notice from the last request, if any; clears it.
    static func take() -> OwnKeyNotice? {
        lock.lock(); defer { lock.unlock() }
        defer { pending = nil }
        return pending
    }
}
