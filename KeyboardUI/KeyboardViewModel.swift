//
//  KeyboardViewModel.swift
//  KeyboardUI (shared)
//
//  Drives both keyboard styles: the typing keyboard (keys + a side AI panel)
//  and the AI-only panel. Tapping a tool rewrites the text in the field in
//  place; Undo puts the original back.
//

import Foundation
import Combine
import SwiftUI

// MARK: - Models

/// A rewrite or reply that has been put in the field, kept so it can be undone.
struct KeyboardApplied: Equatable {
    let id = UUID()
    /// "Improve", "Reply"… shown as "Improve applied". Localized, display only.
    let title: String
    let original: String
    let output: String
}

/// The Reply tab: the copied message and the replies suggested for it.
/// No suggestions yet = the start screen.
struct KeyboardReplies: Equatable {
    let message: String?
    let suggestions: [String]

    static let empty = KeyboardReplies(message: nil, suggestions: [])
}

enum KeyboardActionData: Equatable {
    case idle
    case applied(KeyboardApplied)
}

/// One choice in the AI panel's "AI tools use" list.
struct KeyboardEngineOption: Identifiable, Equatable {
    let engine: AIEngine
    /// "Key Brain AI", "Gemini", "ChatGPT".
    let title: String
    /// The model it uses, e.g. "gemini-flash-latest" (Key Brain AI: a short note).
    let detail: String
    let isSelected: Bool

    var id: String { engine.storedValue }
}

/// What AI tools run on, for the switcher in the AI panel.
struct KeyboardEngines: Equatable {
    /// Key Brain AI plus each provider with a saved key. Empty = no switcher.
    let options: [KeyboardEngineOption]

    var selected: KeyboardEngineOption? { options.first(where: \.isSelected) }
    /// Only worth showing when there is something to switch to.
    var canSwitch: Bool { options.count > 1 }
}

enum KeyboardError: LocalizedError {
    case emptyField
    case textChanged
    case needsFullAccess
    case needsSubscription
    /// Own Key plan without a saved Gemini/ChatGPT key.
    case needsOwnKey

    var errorDescription: String? {
        switch self {
        case .emptyField:
            return String(localized: "Type something first, then pick a tool.",
                          comment: "Keyboard error: an AI tool was tapped while the text field is empty")
        case .textChanged:
            return String(localized: "Your text changed, so nothing was replaced. Try again.",
                          comment: "Keyboard error: the text was edited while an AI tool was running")
        case .needsFullAccess:
            return String(localized: "Turn on Allow Full Access for Key Brain to use AI tools.",
                          comment: "Keyboard error. 'Allow Full Access' is the iOS keyboard setting: use iOS's own translation of it")
        case .needsSubscription:
            return String(localized: "Start your free trial in the Key Brain app to use AI tools.",
                          comment: "Keyboard error: AI tools need a subscription")
        case .needsOwnKey:
            return String(localized: "Add your Gemini or ChatGPT key in the Key Brain app, or upgrade to Pro.",
                          comment: "Keyboard error: on the Own Key plan without a saved API key. 'Pro' is the plan name")
        }
    }
}

// MARK: - State Enums

enum KeyboardActionState {
    case loading(RefineMode)
    case data(KeyboardActionData)
    case failure(Error)
}

/// A copied message in plain, simple words (Simplify).
struct KeyboardSimplified: Equatable {
    let message: String?
    let text: String?

    static let empty = KeyboardSimplified(message: nil, text: nil)
}

enum KeyboardSimplifyState {
    case loading(message: String)
    case data(KeyboardSimplified)
    case failure(Error)
}

/// Simplify or Translate was tapped with nothing (or only the user's own text) copied.
enum SimplifyError: LocalizedError {
    case noMessage
    case noMessageToTranslate

    var errorDescription: String? {
        switch self {
        case .noMessage:
            return String(localized: "Copy the message you want to simplify, then try again.",
                          comment: "Keyboard error: Simplify was tapped but no message was copied")
        case .noMessageToTranslate:
            return String(localized: "Copy the message you want to translate, then try again.",
                          comment: "Keyboard error: Translate was tapped but no message was copied")
        }
    }
}

enum KeyboardRepliesState {
    case loading(message: String)
    case data(KeyboardReplies)
    case failure(Error)
}

enum KeyboardEnginesState {
    case loading
    case data(KeyboardEngines)
    case failure(Error)
}

// MARK: - ViewState

struct KeyboardViewState {
    // AI panel
    var preview: String = ""
    /// Interface language (see AppLanguage), refreshed when the keyboard appears.
    var languageCode: String = AppLanguage.code
    /// Dark like iOS's own keyboard would be here (see ProxyTextEditor).
    var prefersDarkKeyboard = false
    var action: KeyboardActionState = .data(.idle)
    var category: KeyboardCategory = .rewrite
    /// Rewrite, Tone, and Reply when reply suggestions are available.
    var categories: [KeyboardCategory] = KeyboardCategory.available(replies: false)
    var replies: KeyboardRepliesState = .data(.empty)
    /// Something new was copied since the keyboard last offered a reply:
    /// the strip shows "Reply to copied message".
    var offersReplyToCopy: Bool = false
    /// What AI tools run on (Key Brain AI, or the user's Gemini/ChatGPT key).
    var engines: KeyboardEnginesState = .data(KeyboardEngines(options: []))
    /// The "AI tools use" list is open in the AI panel.
    var isEnginePickerOpen: Bool = false

    /// The user's own key that AI tools run on ("Gemini", "ChatGPT"), shown
    /// while a tool runs. nil when Key Brain AI is used.
    var ownEngineName: String? {
        guard case .data(let engines) = engines, let selected = engines.selected,
              selected.engine != .keyBrain else { return nil }
        return selected.title
    }

    /// There is something to switch to (at least one key saved).
    var canSwitchEngine: Bool {
        if case .data(let engines) = engines { return engines.canSwitch }
        return false
    }

    // Typing keyboard
    var style: KeyboardStyle = .typingAndAI
    var theme: KeyboardTheme = .auto
    var isPanelOpen: Bool = false
    var layer: KeyboardLayer = .letters
    var shift: ShiftState = .once
    var showsGlobeKey: Bool = false
    /// The return key's English id ("return", "send"…), compared in the view;
    /// its caption comes from KeyboardReturnKeyText.
    var returnKeyTitle: String = "return"
    /// Why AI tools are unavailable, if they are (typing always works).
    var aiLock: KeyboardError? = nil
    /// Word suggestions for the word being typed (empty between words).
    var suggestions: [String] = []
    /// A word is being typed: the strip keeps its suggestions layout (even
    /// with nothing to suggest) instead of flipping to the tools mid-word.
    var isTypingWord = false
    /// The sentence just finished seems to have this many spelling mistakes
    /// (the strip offers Fix). nil = nothing to show.
    var possibleMistakes: Int? = nil
    /// The emoji panel is showing in place of the keys.
    var showsEmoji = false
    /// Emoji used lately (read when the panel opens, so it doesn't reshuffle while open).
    var recentEmoji: [String] = []
    /// The copied message in simple words, or translated (the copied-message
    /// tab shows it while open).
    var simplified: KeyboardSimplifyState = .data(.empty)
    /// The result card's title: "In simple words" or "In Sinhala".
    var messageResultTitle = ""
    /// Simplify (false) or Translate (true): what "Try again" repeats.
    var messageResultIsTranslation = false
    /// Where Translate puts copied messages, e.g. "Sinhala" (their language).
    var translateLanguageName = ""
    /// Reply suggestions can be made (own key, or the server supports them).
    /// Without them the copied-message tab is just Simplify.
    var repliesAvailable = false

    /// Simplify is showing something (working, a result or an error).
    var isSimplifyOpen: Bool {
        if case .data(let simplified) = simplified { return simplified.text != nil }
        return true
    }

    var runningMode: RefineMode? {
        if case .loading(let mode) = action { return mode }
        return nil
    }

    /// The last applied rewrite, while it can still be undone.
    var applied: KeyboardApplied? {
        if case .data(.applied(let applied)) = action { return applied }
        return nil
    }

    /// The panel covers the keys in Typing + AI, and is the whole keyboard in AI only.
    var showsPanel: Bool { style == .aiOnly || isPanelOpen }
}

// MARK: - ViewModel

@MainActor
final class KeyboardViewModel: ObservableObject {

    @Published var viewState = KeyboardViewState()

    /// One-tap tools in the strip above the keys (the rest live in the side panel).
    /// The tools on the quick strip: their own pick of up to three, or To
    /// English, their tone and Grammar (see UserProfile.keyboardQuickTools).
    static var quickTools: [QuickTool] {
        KeyboardPersonalization.profile.keyboardQuickTools
    }

    private let editor: ProxyTextEditor
    private let service: AIRefineService
    private let replyService: ReplySuggesting
    private var replyTask: Task<Void, Never>?
    private var simplifyTask: Task<Void, Never>?
    /// False for the in-app preview, which demos the tools before subscribing.
    private let enforcesSubscription: Bool
    /// False for the in-app preview, which shouldn't change the real AI choice.
    private let switchesEngines: Bool
    private let ownKeyStore: OwnKeyStoring
    private var task: Task<Void, Never>?
    private let wordSuggestions = WordSuggestions()
    /// Suggestions already worked out, by word (the spell checker is slow).
    private var suggestionCache: [String: [String]] = [:]
    /// The word the current suggestions are for, so repeat calls (from iOS's
    /// text-changed and cursor-moved notices) do nothing.
    private var suggestedWord: String?
    private var suggestionTask: Task<Void, Never>?
    /// The clipboard check is a slow call to another process: at most once a second.
    private var lastCopyCheck = Date.distantPast
    private var lastShiftTap: Date = .distantPast
    private var lastKeyWasSpace = false
    /// Return leaves this text as it is: the English that Return just made,
    /// the original after Undo, or text that failed to convert. So the second
    /// Return always sends (or starts a new line).
    private var returnKeepsText: String?

    /// Defaults are resolved here (on the main actor), not in the signature.
    init(editor: ProxyTextEditor, service: AIRefineService? = nil, enforcesSubscription: Bool = true,
         switchesEngines: Bool = true, ownKeyStore: OwnKeyStoring? = nil,
         replyService: ReplySuggesting? = nil) {
        self.editor = editor
        self.service = service ?? AppServices.refine
        self.replyService = replyService ?? AppServices.replies
        self.enforcesSubscription = enforcesSubscription
        self.switchesEngines = switchesEngines
        self.ownKeyStore = ownKeyStore ?? KeychainOwnKeyStore()
        reloadSettings()
        refreshContext()
        updateAutoShift()
    }

    // MARK: - Context

    /// Re-reads style, theme and host-field traits (call when the keyboard appears).
    func reloadSettings() {
        refreshAppearance()
        KeyboardPersonalization.reload()
        viewState.translateLanguageName = KeyboardPersonalization.profile.translateLanguage.displayName
        suggestionCache.removeAll()   // the typing language may have changed
        if switchesEngines { LearnedWords.shared.applyReset(token: AppSettingsStore.shared.learnedWordsResetToken) }
        suggestedWord = nil
        lastCopyCheck = .distantPast
        viewState.languageCode = AppLanguage.code
        viewState.style = AppSettingsStore.shared.keyboardStyle
        viewState.theme = AppSettingsStore.shared.keyboardTheme
        // AI-only shows the panel straight away, so it needs the field's text now.
        if viewState.showsPanel { refreshPreview() }
        viewState.showsGlobeKey = editor.needsInputModeSwitchKey
        viewState.returnKeyTitle = editor.returnKeyTitle
        // Without Full Access the App Group (and so Pro status) can't be read.
        let settings = AppSettingsStore.shared
        if !editor.hasFullAccess {
            viewState.aiLock = .needsFullAccess
        } else if enforcesSubscription && !settings.isPro && !settings.hasOwnKeyPlan {
            viewState.aiLock = .needsSubscription
        } else if enforcesSubscription && !OwnKeyRouting.keyBrainAIAllowed(settings: settings)
                    && OwnKeyRouting.activeProvider(store: ownKeyStore, settings: settings) == nil {
            // Own Key plan: AI tools need the user's own key.
            viewState.aiLock = .needsOwnKey
        } else {
            viewState.aiLock = nil
        }
        loadEngines()
    }

    /// Shows the Reply tab only when replies can be suggested: with the user's
    /// own key, or once Key Brain's server supports them. Needs Full Access.
    private func updateCategories() {
        // The copied-message tab needs Full Access (to read what was copied).
        // Simplify always works there; replies only when available.
        let replies = editor.hasFullAccess && replyService.isAvailable
        if viewState.repliesAvailable != replies { viewState.repliesAvailable = replies }
        let categories = KeyboardCategory.available(replies: editor.hasFullAccess)
        if viewState.categories != categories { viewState.categories = categories }
        if !categories.contains(viewState.category) { viewState.category = .rewrite }
    }

    /// Runs after every change in the text field (including each key typed),
    /// so it must stay cheap.
    func refreshContext() {
        // Moving to another field (or app) can change light/dark.
        refreshAppearance()
        // The preview is only shown in the AI panel; updating it while the
        // keys are showing would redraw the whole keyboard on every key.
        if viewState.showsPanel { refreshPreview() }
        updateSuggestions()
        if Date().timeIntervalSince(lastCopyCheck) > 1 {
            lastCopyCheck = Date()
            checkForNewCopy()
        }
    }

    /// Light or dark, matching iOS's own keyboard for this field.
    func refreshAppearance() {
        let dark = editor.prefersDarkKeyboard
        if dark != viewState.prefersDarkKeyboard { viewState.prefersDarkKeyboard = dark }
    }

    private func refreshPreview() {
        let context = editor.contextBeforeInput
        if context != viewState.preview { viewState.preview = context }
    }

    /// Offers "Reply to copied message" once per new copy. Only checks that
    /// something new was copied; the text is read when the user taps.
    func checkForNewCopy() {
        guard viewState.categories.contains(.reply), let count = editor.copyCount,
              count != AppSettingsStore.shared.replyOfferedCopyCount else {
            if viewState.offersReplyToCopy { viewState.offersReplyToCopy = false }
            return
        }
        if !viewState.offersReplyToCopy {
            withAnimation(.easeOut(duration: 0.2)) { viewState.offersReplyToCopy = true }
        }
    }

    /// "Reply to copied message": opens the Reply tab and asks for replies.
    func replyToCopiedMessage() {
        markCopyOffered()
        refreshPreview()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            viewState.category = .reply
            viewState.isEnginePickerOpen = false
            viewState.isPanelOpen = true
        }
        suggestReplies()
    }

    /// "Simplify" on the copied-message offer, or the Simplify quick tool:
    /// opens the copied-message tab and simplifies what was copied.
    func simplifyCopiedMessageFromStrip() {
        markCopyOffered()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            viewState.category = .reply
            viewState.isEnginePickerOpen = false
            viewState.isPanelOpen = true
        }
        simplifyCopiedMessage()
    }

    /// The × on "Reply to copied message".
    func dismissReplyToCopy() {
        markCopyOffered()
    }

    private func markCopyOffered() {
        AppSettingsStore.shared.replyOfferedCopyCount = editor.copyCount
        withAnimation(.easeOut(duration: 0.2)) { viewState.offersReplyToCopy = false }
    }

    // MARK: - Typing

    func tap(_ kind: KeyKind) {
        if case .returnKey = kind, viewState.runningMode == .transliterate { return }   // converting already
        if case .returnKey = kind, convertsOnReturn() {
            convertOnReturn()
            return
        }
        clearFinishedStatus()
        if endsWord(kind) { learnCurrentWord() }
        // Typing on hides the mistake hint; it's checked again at the next sentence end.
        if viewState.possibleMistakes != nil, case .character = kind { viewState.possibleMistakes = nil }
        defer { if endsSentence(kind) { scheduleMistakeCheck() } }
        switch kind {
        case .character(let character):
            let text = viewState.layer == .letters && viewState.shift != .off
                ? character.uppercased() : character
            editor.insertText(text)
            lastKeyWasSpace = false
            if viewState.shift == .once { viewState.shift = .off }
            updateAutoShift()

        case .space:
            insertSpace()

        case .delete:
            editor.deleteBackward()
            lastKeyWasSpace = false
            updateAutoShift()

        case .shift:
            toggleShift()

        case .layer(let layer):
            viewState.layer = layer
            if layer == .letters { updateAutoShift() }

        case .emoji:
            viewState.recentEmoji = RecentEmoji.all
            viewState.showsEmoji = true
            return

        case .globe:
            editor.advanceToNextInputMode()

        case .returnKey:
            editor.insertText("\n")
            lastKeyWasSpace = false
            updateAutoShift()
        }
        updateSuggestions()
    }

    // MARK: - English on Return

    /// Return turns a message typed in their own language into English, so
    /// there's no tool to open: type, Return, check it, send. Only in
    /// chat-like fields (Return or Send, not Search or Go), when most of the
    /// message isn't English. (Not tied to the onboarding typing language:
    /// people who skipped it, or picked English, type Singlish too.)
    private func convertsOnReturn() -> Bool {
        guard switchesEngines, viewState.style == .typingAndAI, viewState.aiLock == nil,
              ["return", "send"].contains(viewState.returnKeyTitle),
              AppSettingsStore.shared.convertsOnReturn else { return false }
        let message = editor.contextBeforeInput
        guard !message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              message != returnKeepsText, message != viewState.applied?.output else { return false }
        if Self.isMostlyOtherScript(message) { return true }
        // Learned words are left out: they include the user's own romanized words.
        let check = wordSuggestions.misspellings(in: message) { _ in false }
        return check.words > 0 && check.count * 2 > check.words
    }

    /// Most letters aren't Latin: typed in its own script (中文, 日本語,
    /// العربية, हिन्दी, සිංහල…). The English spell check can't judge these:
    /// Chinese and Japanese have no spaces, so a sentence is one "word".
    static func isMostlyOtherScript(_ text: String) -> Bool {
        var latin = 0, other = 0
        for scalar in text.unicodeScalars where scalar.properties.isAlphabetic {
            if scalar.value <= 0x024F || (0x1E00...0x1EFF).contains(scalar.value) { latin += 1 } else { other += 1 }
        }
        return other > latin
    }

    private func convertOnReturn() {
        let message = editor.contextBeforeInput
        returnKeepsText = message   // if it fails, the next Return sends it as typed
        run(.transliterate, targetLanguage: nil, title: RefineMode.transliterate.title) { [weak self] output in
            self?.returnKeepsText = output
        }
    }

    // MARK: - Suggestions and cursor

    /// Replaces the word being typed with a suggestion and adds a space.
    func applySuggestion(_ suggestion: String) {
        let word = WordSuggestions.currentWord(in: editor.contextBeforeInput)
        for _ in 0..<word.count { editor.deleteBackward() }
        editor.insertText(suggestion + " ")
        if switchesEngines { LearnedWords.shared.learn(suggestion) }
        lastKeyWasSpace = true
        clearFinishedStatus()
        updateAutoShift()
        updateSuggestions()
    }

    /// The text before the cursor (next-letter prediction reads its end).
    var typingContext: String { editor.contextBeforeInput }

    /// Held delete, after a moment: removes the word before the cursor (and
    /// the spaces after it), like iOS.
    func deleteWordBackward() {
        let context = editor.contextBeforeInput
        guard !context.isEmpty else { return }
        let trailingSpaces = context.reversed().prefix { $0 == " " }.count
        let word = context.dropLast(trailingSpaces).reversed().prefix { !$0.isWhitespace }.count
        for _ in 0..<max(1, trailingSpaces + word) { editor.deleteBackward() }
        lastKeyWasSpace = false
        updateAutoShift()
        updateSuggestions()
    }

    // MARK: - Possible mistakes (checked at the end of each sentence)

    private var mistakeTask: Task<Void, Never>?

    /// Return, or space after . ? !
    private func endsSentence(_ kind: KeyKind) -> Bool {
        switch kind {
        case .returnKey: return true
        case .space:
            let context = editor.contextBeforeInput.dropLast()
            return context.last.map { ".?!".contains($0) } ?? false
        default: return false
        }
    }

    /// Checks the sentence just finished with the on-device spelling
    /// dictionary (free, no AI), a moment later so typing isn't held up.
    /// Skips text that's mostly not English (romanized typing) and the
    /// user's own words.
    private func scheduleMistakeCheck() {
        guard viewState.style == .typingAndAI, switchesEngines else { return }
        mistakeTask?.cancel()
        mistakeTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard let self, !Task.isCancelled else { return }
            let context = editor.contextBeforeInput.trimmingCharacters(in: .whitespacesAndNewlines)
            let body = context.dropLast()   // without the final . ? !
            let start = body.lastIndex(where: { ".?!\n".contains($0) }).map { body.index(after: $0) } ?? body.startIndex
            let sentence = String(body[start...])
            let result = wordSuggestions.misspellings(in: sentence) { LearnedWords.shared.knows($0) }
            let mostlyEnglish = result.words >= 3 && Double(result.count) / Double(result.words) <= 0.34
            let issues = mostlyEnglish && result.count > 0 ? result.count : nil
            withAnimation(.easeOut(duration: 0.2)) { viewState.possibleMistakes = issues }
        }
    }

    /// "Fix" on the mistake hint: the Grammar tool on the text (with Undo).
    func fixMistakes() {
        viewState.possibleMistakes = nil
        apply(.grammar)
    }

    func dismissMistakes() {
        withAnimation(.easeOut(duration: 0.2)) { viewState.possibleMistakes = nil }
    }

    // MARK: - Learning the user's words

    /// Space, return and punctuation finish the word being typed.
    private func endsWord(_ kind: KeyKind) -> Bool {
        switch kind {
        case .space, .returnKey: return true
        case .character(let character):
            return !character.contains(where: { $0.isLetter || $0.isNumber || $0 == "'" })
        default: return false
        }
    }

    /// Remembers the word just finished (only in the real keyboard, not the
    /// in-app preview).
    private func learnCurrentWord() {
        guard switchesEngines else { return }
        let word = WordSuggestions.currentWord(in: editor.contextBeforeInput)
        if !word.isEmpty { LearnedWords.shared.learn(word) }
    }

    // MARK: - Emoji

    func insertEmoji(_ emoji: String) {
        clearFinishedStatus()
        editor.insertText(emoji)
        RecentEmoji.add(emoji)
        lastKeyWasSpace = false
        updateAutoShift()
        updateSuggestions()
    }

    /// ABC on the emoji panel: back to the letters.
    func closeEmoji() {
        viewState.showsEmoji = false
        if viewState.layer != .letters { viewState.layer = .letters }
        updateAutoShift()
    }

    /// Space-bar trackpad: move the cursor by characters.
    func moveCursor(by offset: Int) {
        editor.moveCursor(by: offset)
        lastKeyWasSpace = false
    }

    /// Suggestions for the word being typed. The spell checker is slow, so
    /// results are cached per word and worked out just after the key has
    /// drawn, never in the way of the next key.
    private func updateSuggestions() {
        guard viewState.style == .typingAndAI else {
            suggestedWord = nil
            if !viewState.suggestions.isEmpty { viewState.suggestions = [] }
            return
        }
        let word = WordSuggestions.currentWord(in: editor.contextBeforeInput)
        guard word != suggestedWord else { return }
        suggestedWord = word
        // Changes only at word boundaries, so it doesn't redraw on every key.
        if viewState.isTypingWord != !word.isEmpty { viewState.isTypingWord = !word.isEmpty }
        suggestionTask?.cancel()

        // The user's own words come first and are instant (no spell check).
        let learned = switchesEngines ? LearnedWords.shared.completions(for: word) : []
        if word.isEmpty {
            showSuggestions([])
        } else if let cached = suggestionCache[word] {
            showSuggestions(Self.merge(learned, cached))
        } else {
            if !learned.isEmpty { showSuggestions(learned) }
            suggestionTask = Task { [weak self] in
                // The spell checker runs on the main thread, so wait until typing
                // pauses: in a fast burst it never runs, and never holds up a key.
                try? await Task.sleep(for: .milliseconds(140))
                guard let self, !Task.isCancelled, self.suggestedWord == word else { return }
                // Romanized typing (Singlish, Hinglish…): English spelling fixes
                // would only "correct" their words ("heta" → "hate"), and they're
                // the slow part of the spell check. Completions stay, for the
                // English words mixed in.
                // A word they've taught the keyboard isn't a misspelling either.
                let romanized = KeyboardPersonalization.profile.typing?.isRomanized ?? false
                let known = self.switchesEngines && LearnedWords.shared.knows(word)
                let next = self.wordSuggestions.suggestions(for: word, spellingFixes: !romanized && !known)
                if self.suggestionCache.count > 400 { self.suggestionCache.removeAll() }
                self.suggestionCache[word] = next
                self.showSuggestions(Self.merge(learned, next))
            }
        }
    }

    /// Learned words first, then the dictionary's, two at most, no repeats.
    private static func merge(_ learned: [String], _ dictionary: [String]) -> [String] {
        var seen = Set<String>()
        return (learned + dictionary).filter { seen.insert($0.lowercased()).inserted }.prefix(2).map { $0 }
    }

    private func showSuggestions(_ next: [String]) {
        if next != viewState.suggestions { viewState.suggestions = next }
    }

    /// Double-space types ". " like the system keyboard; space also returns
    /// from the numbers/symbols layers to letters.
    private func insertSpace() {
        let context = editor.contextBeforeInput
        if lastKeyWasSpace, context.hasSuffix(" "),
           let beforeSpace = context.dropLast().last, beforeSpace.isLetter || beforeSpace.isNumber {
            editor.deleteBackward()
            editor.insertText(". ")
            lastKeyWasSpace = false
        } else {
            editor.insertText(" ")
            lastKeyWasSpace = true
        }
        if viewState.layer != .letters { viewState.layer = .letters }
        updateAutoShift()
    }

    /// Tap: one capital. Double-tap: caps lock. Tap again: off.
    private func toggleShift() {
        let now = Date()
        defer { lastShiftTap = now }
        switch viewState.shift {
        case .off:
            viewState.shift = .once
        case .once:
            viewState.shift = now.timeIntervalSince(lastShiftTap) < 0.35 ? .locked : .off
        case .locked:
            viewState.shift = .off
        }
    }

    /// Capitalise the first letter of the field and of each sentence.
    private func updateAutoShift() {
        guard viewState.layer == .letters, viewState.shift != .locked else { return }
        let context = editor.contextBeforeInput
        let trimmed = context.trimmingCharacters(in: .whitespaces)
        let startsSentence = context.isEmpty
            || context.hasSuffix("\n")
            || (context.hasSuffix(" ") && [".", "!", "?"].contains(where: { trimmed.hasSuffix($0) }))
        // Only write when it changes: every write to viewState redraws the
        // whole keyboard, and this runs on every key.
        let shift: ShiftState = startsSentence ? .once : .off
        if viewState.shift != shift { viewState.shift = shift }
    }

    // MARK: - AI engine (Key Brain AI / the user's own keys)

    /// Reads which keys are saved and what AI tools use. Needs Full Access:
    /// without it the keyboard can't read the shared settings or the Keychain.
    func loadEngines() {
        defer { updateCategories() }
        guard switchesEngines, FeatureFlags.ownAPIKey, editor.hasFullAccess else {
            viewState.engines = .data(KeyboardEngines(options: []))
            viewState.isEnginePickerOpen = false
            return
        }
        do {
            let settings = AppSettingsStore.shared
            let active = OwnKeyRouting.activeProvider(store: ownKeyStore, settings: settings)
            var options: [KeyboardEngineOption] = []
            // Own Key plan: Key Brain AI isn't offered.
            if OwnKeyRouting.keyBrainAIAllowed(settings: settings) {
                options.append(KeyboardEngineOption(
                    engine: .keyBrain, title: "Key Brain AI",
                    detail: String(localized: "Included with Key Brain",
                                   comment: "Under 'Key Brain AI' in the keyboard's AI choice list (vs. the user's own Gemini/ChatGPT key)"),
                    isSelected: active == nil
                ))
            }
            for provider in AIProvider.allCases where try ownKeyStore.savedKey(for: provider) != nil {
                options.append(KeyboardEngineOption(
                    engine: .own(provider), title: provider.shortName,
                    detail: OwnKeyRouting.model(for: provider, settings: settings),
                    isSelected: provider == active
                ))
            }
            let engines = KeyboardEngines(options: options)
            viewState.engines = .data(engines)
            if !engines.canSwitch { viewState.isEnginePickerOpen = false }
        } catch {
            viewState.engines = .failure(error)
        }
    }

    /// Opens the AI panel with the "AI tools use" list showing (long-press on
    /// the ✦ tab, or Switch after a key error).
    func openEngines() {
        loadEngines()
        guard viewState.canSwitchEngine else {
            openPanel()
            return
        }
        clearFinishedStatus()
        refreshPreview()
        refreshContext()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            viewState.isPanelOpen = true
            viewState.isEnginePickerOpen = true
        }
    }

    func toggleEnginePicker() {
        withAnimation(.easeOut(duration: 0.18)) { viewState.isEnginePickerOpen.toggle() }
    }

    /// Switches what AI tools run on, then closes the list.
    func selectEngine(_ engine: AIEngine) {
        guard switchesEngines else { return }
        if engine == .keyBrain && !OwnKeyRouting.keyBrainAIAllowed() { return }
        AppSettingsStore.shared.aiEngine = engine
        loadEngines()
        withAnimation(.easeOut(duration: 0.18)) { viewState.isEnginePickerOpen = false }
    }

    // MARK: - AI panel

    func openPanel() {
        refreshPreview()
        refreshContext()
        loadEngines()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) { viewState.isPanelOpen = true }
    }

    func closePanel() {
        withAnimation(.easeInOut(duration: 0.22)) {
            viewState.isPanelOpen = false
            viewState.isEnginePickerOpen = false
        }
    }

    func select(_ category: KeyboardCategory) {
        viewState.category = category
        viewState.isEnginePickerOpen = false
    }

    // MARK: - Reply suggestions

    /// Reads the copied message and asks for replies. What's typed in the
    /// field (if anything) is the user's idea, and the replies follow it.
    func suggestReplies() {
        if let lock = viewState.aiLock {
            viewState.replies = .failure(lock)
            return
        }
        guard let copied = editor.copiedText()?.trimmingCharacters(in: .whitespacesAndNewlines), !copied.isEmpty else {
            viewState.replies = .failure(ReplyError.noMessage)
            return
        }
        if viewState.offersReplyToCopy { markCopyOffered() }
        closeSimplify()
        let draft = editor.contextBeforeInput.trimmingCharacters(in: .whitespacesAndNewlines)
        // A copied message that is just the text in the field isn't a received message.
        guard copied != draft else {
            viewState.replies = .failure(ReplyError.noMessage)
            return
        }

        replyTask?.cancel()
        clearFinishedStatus()
        withAnimation(.easeOut(duration: 0.2)) { viewState.replies = .loading(message: copied) }
        replyTask = Task { [weak self] in
            guard let self else { return }
            do {
                let suggestions = try await replyService.suggestReplies(to: copied, draft: draft.isEmpty ? nil : draft)
                if Task.isCancelled { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    self.viewState.replies = .data(KeyboardReplies(message: copied, suggestions: suggestions))
                }
            } catch is CancellationError {
                // superseded or cancelled
            } catch {
                if Task.isCancelled { return }
                withAnimation(.easeOut(duration: 0.2)) { self.viewState.replies = .failure(error) }
            }
        }
    }

    /// Puts a reply in the field, in place of anything typed there (the idea
    /// it was written from). Undo puts that text back.
    func insertReply(_ reply: String) {
        let original = editor.contextBeforeInput
        editor.replaceContextBefore(with: reply)
        refreshContext()
        updateAutoShift()
        let applied = KeyboardApplied(
            title: String(localized: "Reply", comment: "Name of the reply action, shown as '<name> applied' after a suggested reply is put in the field"),
            original: original, output: reply
        )
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .data(.applied(applied)) }
        autoClear(after: 6, ifStill: applied.id)
        if viewState.style == .typingAndAI, viewState.isPanelOpen { closePanel() }
    }

    // MARK: - Simplify (a copied message in simple words)

    /// The longest message sent to be simplified (a very long one is cut here).
    private static let simplifyLimit = 8000

    /// Rewrites the copied message in plain, simple words, to read: it's shown
    /// in the panel and never put in the text field.
    func simplifyCopiedMessage() {
        runOnCopiedMessage(mode: .simplify, targetLanguage: nil,
                           title: String(localized: "In simple words", comment: "Header above a copied message rewritten in plain words (keyboard Simplify)"),
                           noMessage: .noMessage)
    }

    /// Translates the copied message into the language they picked (onboarding
    /// or Settings), to read: shown in the panel, never put in the field.
    func translateCopiedMessage() {
        let language = KeyboardPersonalization.profile.translateLanguage
        runOnCopiedMessage(mode: .translate, targetLanguage: language.code,
                           title: String(localized: "In \(language.displayName)",
                                         comment: "Header above a copied message translated into a language, e.g. In Sinhala"),
                           noMessage: .noMessageToTranslate)
    }

    /// "Translate" on the copied-message offer, or the Translate quick tool.
    func translateCopiedMessageFromStrip() {
        markCopyOffered()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.88)) {
            viewState.category = .reply
            viewState.isEnginePickerOpen = false
            viewState.isPanelOpen = true
        }
        translateCopiedMessage()
    }

    /// The language picked on a translation's title: saved for next time
    /// (shared with the app) and the message translated again.
    func chooseTranslateLanguage(_ language: Language) {
        var profile = AppSettingsStore.shared.userProfile
        profile.translateTo = language.code
        AppSettingsStore.shared.userProfile = profile
        KeyboardPersonalization.reload()
        viewState.translateLanguageName = language.displayName
        translateCopiedMessage()
    }

    /// "Try again" on the result card: the same action again.
    func retryMessageResult() {
        viewState.messageResultIsTranslation ? translateCopiedMessage() : simplifyCopiedMessage()
    }

    private func runOnCopiedMessage(mode: RefineMode, targetLanguage: String?, title: String, noMessage: SimplifyError) {
        viewState.messageResultTitle = title
        viewState.messageResultIsTranslation = mode == .translate
        if let lock = viewState.aiLock {
            viewState.simplified = .failure(lock)
            return
        }
        guard let copied = editor.copiedText()?.trimmingCharacters(in: .whitespacesAndNewlines), !copied.isEmpty,
              copied != editor.contextBeforeInput.trimmingCharacters(in: .whitespacesAndNewlines) else {
            viewState.simplified = .failure(noMessage)
            return
        }
        if viewState.offersReplyToCopy { markCopyOffered() }
        simplifyTask?.cancel()
        let input = String(copied.prefix(Self.simplifyLimit))
        withAnimation(.easeOut(duration: 0.2)) { viewState.simplified = .loading(message: copied) }
        simplifyTask = Task { [weak self] in
            guard let self else { return }
            do {
                let text = try await service.refine(input, mode: mode, targetLanguage: targetLanguage, source: nil)
                if Task.isCancelled { return }
                withAnimation(.easeOut(duration: 0.2)) {
                    self.viewState.simplified = .data(KeyboardSimplified(message: copied, text: text))
                }
            } catch is CancellationError {
                // closed or superseded
            } catch {
                if Task.isCancelled { return }
                withAnimation(.easeOut(duration: 0.2)) { self.viewState.simplified = .failure(error) }
            }
        }
    }

    /// Back to the copied-message start screen.
    func closeSimplify() {
        simplifyTask?.cancel()
        guard viewState.isSimplifyOpen else { return }
        withAnimation(.easeOut(duration: 0.2)) { viewState.simplified = .data(.empty) }
    }

    /// Back to the Reply start screen (for a different message).
    func resetReplies() {
        replyTask?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { viewState.replies = .data(.empty) }
    }

    // MARK: - Tools (rewrite the field in place)

    /// Rewrites the text before the cursor with `mode`. In Typing + AI the panel
    /// closes so progress and Undo show in the strip above the keys.
    func apply(_ mode: RefineMode) {
        run(mode, targetLanguage: nil, title: mode.title)
    }

    /// "Write for a situation": the short idea in the field becomes a whole
    /// message for `situation` (replacing it, with Undo).
    func compose(_ situation: WritingSituation) {
        run(.compose, targetLanguage: situation.rawValue, title: situation.title)
    }

    private func run(_ mode: RefineMode, targetLanguage: String?, title: String,
                     onApplied: ((String) -> Void)? = nil) {
        if let lock = viewState.aiLock {
            setFailure(lock)
            return
        }
        task?.cancel()
        let input = editor.contextBeforeInput

        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            setFailure(KeyboardError.emptyField)
            return
        }

        viewState.isEnginePickerOpen = false
        if viewState.style == .typingAndAI, viewState.isPanelOpen { closePanel() }
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .loading(mode) }

        task = Task { [weak self] in
            guard let self else { return }
            do {
                let output = try await service.refine(input, mode: mode, targetLanguage: targetLanguage, source: nil)
                if Task.isCancelled { return }
                // Never overwrite text typed while the tool was running.
                guard editor.contextBeforeInput == input else {
                    setFailure(KeyboardError.textChanged)
                    return
                }
                editor.replaceContextBefore(with: output)
                refreshContext()
                updateAutoShift()
                let applied = KeyboardApplied(title: title, original: input, output: output)
                onApplied?(output)
                withAnimation(.easeOut(duration: 0.2)) { self.viewState.action = .data(.applied(applied)) }
                autoClear(after: 6, ifStill: applied.id)
            } catch is CancellationError {
                // superseded by another tool or cancelled
            } catch {
                if Task.isCancelled { return }
                setFailure(error)
            }
        }
    }

    /// Puts the original text back, if the field still holds the rewrite.
    func undo() {
        guard let applied = viewState.applied else { return }
        if editor.contextBeforeInput == applied.output {
            editor.replaceContextBefore(with: applied.original)
            returnKeepsText = applied.original   // they want it as typed
        }
        refreshContext()
        updateAutoShift()
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .data(.idle) }
    }

    func cancel() {
        task?.cancel()
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .data(.idle) }
    }

    /// Hides a finished "applied" or error message (the text is kept).
    func clearStatus() {
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .data(.idle) }
    }

    func nextKeyboard() {
        editor.advanceToNextInputMode()
    }

    private func clearFinishedStatus() {
        switch viewState.action {
        case .data(.applied), .failure: viewState.action = .data(.idle)
        case .loading, .data(.idle): break
        }
    }

    private func setFailure(_ error: Error) {
        withAnimation(.easeOut(duration: 0.2)) { viewState.action = .failure(error) }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard let self, case .failure = viewState.action else { return }
            clearStatus()
        }
    }

    private func autoClear(after seconds: Double, ifStill id: UUID) {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(seconds))
            guard let self, viewState.applied?.id == id else { return }
            clearStatus()
        }
    }
}
