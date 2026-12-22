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
    /// Shown instead of "… applied" when the user should know something,
    /// e.g. their Gemini credit ran out and ChatGPT did it.
    var note: String? = nil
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
    /// The user hasn't agreed (in the app) to send text to Google and OpenAI.
    case needsConsent
    /// A card number, one-time code or password field.
    case sensitiveField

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
        case .needsConsent:
            return AIConsentError.required.errorDescription
        case .sensitiveField:
            return String(localized: "AI tools are off in card, code and password fields, so nothing here is sent.",
                          comment: "Keyboard message: AI tools tapped in a credit card number, one-time code or password field")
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

/// What the strip offers to paste when nothing is selected.
enum KeyboardPasteOffer: Equatable {
    /// A link was copied (nothing to reply to, so the strip offers to paste it).
    case link
    /// Text was just cut with the keyboard's Cut.
    case cut
}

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
    /// "Paste link" after a link was copied, or "Paste" after Cut.
    var pasteOffer: KeyboardPasteOffer?
    /// Text is selected in the field: the strip shows Cut, Copy, Paste.
    var hasSelection: Bool = false
    /// There's something on the clipboard to paste (Full Access only).
    var canPaste: Bool = false
    /// Copy was just tapped (the button says "Copied" for a moment).
    var justCopied: Bool = false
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
    /// Swipe typing is on (Settings) and the keys type English.
    var swipes = false
    var showsGlobeKey: Bool = false
    /// The language the keys type now, and the ones the language key cycles.
    var inputLanguage: KeyboardInputLanguage = .english
    var inputLanguages: [KeyboardInputLanguage] = [.english]
    var sinhalaStyle: SinhalaKeyboardStyle = .phonetic
    var tamilStyle: TamilKeyboardStyle = .phonetic
    /// How Hindi, Marathi and Nepali are typed (Phonetic when missing).
    var devanagariStyles: [DevanagariLanguage: DevanagariKeyboardStyle] = [:]
    var frenchStyle: FrenchKeyboardStyle = .azerty
    /// The return key's English id ("return", "send"…), compared in the view;
    /// its caption comes from KeyboardReturnKeyText.
    var returnKeyTitle: String = "return"
    /// Why AI tools are unavailable, if they are (typing always works).
    var aiLock: KeyboardError? = nil
    /// Word suggestions for the word being typed (empty between words).
    var suggestions: [String] = []
    /// What space will change the word being typed to (autocorrect), if anything.
    var correction: KeyboardCorrection? = nil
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

    /// QWERTY, or the language's own letters on the keys.
    var letters: KeyboardLetters {
        switch inputLanguage {
        case .english: return .english
        case .sinhala: return sinhalaStyle == .wijesekara ? .sinhalaKeys : .english
        case .tamil: return tamilStyle == .tamil99 ? .tamilKeys : .english
        case .hindi, .marathi, .nepali:
            guard let script = inputLanguage.devanagari, devanagariStyles[script] == .inscript else { return .english }
            return .devanagariKeys(script)
        case .french: return frenchStyle == .azerty ? .azerty : .english
        }
    }

    /// Typing Sinhala, Tamil, Hindi, Marathi or Nepali with English letters (they turn into its script).
    var typesPhonetically: Bool { inputLanguage.hasOwnScript && letters == .english }

    /// Letters that show accents when held (French: e → é è ê ë).
    var accents: [String: [String]] {
        inputLanguage == .french && layer == .letters ? FrenchAccents.byKey : [:]
    }

    /// Near-miss taps lean on French letter odds while typing French.
    var letterLanguage: TypingLanguage? { inputLanguage == .french ? .french : nil }

    /// The language key's label (the language typing now), only when there's
    /// another language to switch to.
    var languageKey: String? { inputLanguages.count > 1 ? inputLanguage.keyLabel : nil }

    /// Phonetic typing: the letter each English key gives, drawn small in
    /// the key's corner (k ක, or க in Tamil). Keyed by the key's lowercase
    /// letter; follows shift (t ට, T ඨ). Empty otherwise.
    var keyHints: [String: String] {
        guard typesPhonetically, layer == .letters else { return [:] }
        return PhoneticKeyHints.hints(for: inputLanguage, shifted: shift != .off)
    }

    /// The space bar names the language typing now when there are two.
    var spaceTitle: String? { inputLanguages.count > 1 ? inputLanguage.nativeName : nil }
}

/// Autocorrect's plan for the word being typed: shown in the strip as the
/// word as typed (tap to keep it) and the correction (what space will put in).
struct KeyboardCorrection: Equatable {
    let typed: String
    let corrected: String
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
    /// The word the last swipe typed (with a space after it) and the other
    /// guesses, offered in the suggestion bar until the next key.
    private var lastSwipe: (word: String, others: [String])?
    /// Return leaves this text as it is: the English that Return just made,
    /// the original after Undo, or text that failed to convert. So the second
    /// Return always sends (or starts a new line).
    private var returnKeepsText: String?
    /// Phonetic Sinhala: the English letters of the word being typed, and the
    /// Sinhala showing in the field for them (redrawn on every letter).
    private var phoneticWord = ""
    private var phoneticShown = ""
    /// Sinhala keys: the kombuva typed before its letter.
    private var wijesekara = SinhalaWijesekara()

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
        if switchesEngines {
            LearnedWords.shared.applyReset(token: AppSettingsStore.shared.learnedWordsResetToken)
            NextWords.shared.applyReset(token: AppSettingsStore.shared.learnedWordsResetToken)
        }
        suggestedWord = nil
        lastCopyCheck = .distantPast
        viewState.languageCode = AppLanguage.code
        viewState.inputLanguages = AppSettingsStore.shared.keyboardInputLanguages
        viewState.sinhalaStyle = AppSettingsStore.shared.sinhalaKeyboardStyle
        viewState.tamilStyle = AppSettingsStore.shared.tamilKeyboardStyle
        viewState.devanagariStyles = Dictionary(uniqueKeysWithValues: DevanagariLanguage.allCases.map {
            ($0, AppSettingsStore.shared.devanagariKeyboardStyle(for: $0))
        })
        viewState.frenchStyle = AppSettingsStore.shared.frenchKeyboardStyle
        setInputLanguage(AppSettingsStore.shared.keyboardInputLanguage)
        viewState.style = AppSettingsStore.shared.keyboardStyle
        viewState.theme = AppSettingsStore.shared.keyboardTheme
        KeyTouchView.playsKeyTaps = AppSettingsStore.shared.keyTaps
        // AI-only shows the panel straight away, so it needs the field's text now.
        if viewState.showsPanel { refreshPreview() }
        viewState.showsGlobeKey = editor.needsInputModeSwitchKey
        viewState.returnKeyTitle = editor.returnKeyTitle
        updateAILock()
        loadEngines()
    }

    /// Which reason, if any, keeps the AI tools off here.
    private func updateAILock() {
        // Without Full Access the App Group (and so Pro status) can't be read.
        let settings = AppSettingsStore.shared
        if editor.isSensitiveField {
            // A card number, one-time code or password field: nothing is sent.
            viewState.aiLock = .sensitiveField
        } else if !editor.hasFullAccess {
            viewState.aiLock = .needsFullAccess
        } else if switchesEngines && settings.aiConsent != .granted {
            // Nothing goes to Google or OpenAI before they agree in the app.
            viewState.aiLock = .needsConsent
        } else if enforcesSubscription && !settings.isPro && !settings.hasOwnKeyPlan {
            viewState.aiLock = .needsSubscription
        } else if enforcesSubscription && !OwnKeyRouting.keyBrainAIAllowed(settings: settings)
                    && OwnKeyRouting.activeProvider(store: ownKeyStore, settings: settings) == nil {
            // Own Key plan: AI tools need the user's own key.
            viewState.aiLock = .needsOwnKey
        } else {
            viewState.aiLock = nil
        }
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

    private var contextRefreshPending = false

    /// For iOS's text-changed and cursor-moved notices. They come for every
    /// key (usually both), and in a burst for each letter a rewrite deletes:
    /// one refresh per turn of the run loop is enough, after the key is done.
    func scheduleContextRefresh() {
        guard !contextRefreshPending else { return }
        contextRefreshPending = true
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.contextRefreshPending = false
            self.refreshContext()
        }
    }

    /// Runs after every change in the text field (including each key typed),
    /// so it must stay cheap.
    func refreshContext() {
        // The cursor moved, or the text changed some other way: the Sinhala
        // word being typed is finished.
        if !phoneticWord.isEmpty, !contextEnds(with: phoneticShown) { endSinhalaWord() }
        // Moving to another field (or app) can change light/dark, and whether
        // it's a card, code or password field.
        refreshAppearance()
        if editor.isSensitiveField != (viewState.aiLock == .sensitiveField) { updateAILock() }
        // The preview is only shown in the AI panel; updating it while the
        // keys are showing would redraw the whole keyboard on every key.
        if viewState.showsPanel { refreshPreview() }
        updateSuggestions()
        updateSelection()
        if Date().timeIntervalSince(lastCopyCheck) > 1 {
            lastCopyCheck = Date()
            checkForNewCopy()
        }
    }

    // MARK: - Cut, copy and paste

    /// Selected text shows Cut, Copy and Paste in the strip (Full Access only:
    /// a keyboard can't use the clipboard without it).
    private func updateSelection() {
        let selected = editor.hasFullAccess && editor.selectedText != nil
        if viewState.hasSelection != selected {
            withAnimation(.easeOut(duration: 0.15)) { viewState.hasSelection = selected }
        }
        if selected {
            let canPaste = editor.canPaste
            if viewState.canPaste != canPaste { viewState.canPaste = canPaste }
        }
    }

    func copySelection() {
        guard let text = editor.selectedText else { return }
        editor.copyToClipboard(text)
        markCopyOffered()   // their own copy: no "Reply to copied message"
        viewState.justCopied = true
        viewState.canPaste = true
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(1.2))
            self?.viewState.justCopied = false
        }
    }

    func cutSelection() {
        guard let text = editor.selectedText else { return }
        editor.copyToClipboard(text)
        markCopyOffered()
        editor.deleteBackward()   // with a selection, deletes just the selection
        afterEdit()
        // Nothing is selected now, so the strip offers Paste until they type or close it.
        withAnimation(.easeOut(duration: 0.2)) { viewState.pasteOffer = .cut }
    }

    /// Pastes the clipboard at the cursor (over the selection, if any).
    func paste() {
        guard let text = editor.clipboardText(), !text.isEmpty else { return }
        lastSwipe = nil
        editor.insertText(text)
        markCopyOffered()   // used: no offer for it any more
        afterEdit()
    }

    private func afterEdit() {
        clearFinishedStatus()
        lastCorrection = nil
        lastKeyWasSpace = false
        updateAutoShift()
        updateSuggestions()
        updateSelection()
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
        // A copied link: offered for pasting (there's nothing to reply to).
        let newLink = editor.linkCopyCount.map { $0 != AppSettingsStore.shared.replyOfferedCopyCount } ?? false
        let offer: KeyboardPasteOffer? = newLink ? .link : (viewState.pasteOffer == .cut ? .cut : nil)
        if viewState.pasteOffer != offer {
            withAnimation(.easeOut(duration: 0.2)) { viewState.pasteOffer = offer }
        }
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
        AppSettingsStore.shared.replyOfferedCopyCount = editor.copyCount ?? editor.linkCopyCount
        withAnimation(.easeOut(duration: 0.2)) {
            viewState.offersReplyToCopy = false
            viewState.pasteOffer = nil
        }
    }

    // MARK: - Typing

    func tap(_ kind: KeyKind) {
        if case .returnKey = kind, viewState.runningMode == .transliterate { return }   // converting already
        if keyAfterSwipe(kind) { return }
        if viewState.pasteOffer == .cut { viewState.pasteOffer = nil }   // typing on instead
        if endsSinhalaWord(kind) { endSinhalaWord() }
        if case .returnKey = kind, convertsOnReturn() {
            convertOnReturn()
            return
        }
        clearFinishedStatus()
        // Delete right after a correction takes it back; any other key keeps it.
        if case .delete = kind, undoCorrection() {
            lastKeyWasSpace = false
            updateAutoShift()
            updateSuggestions()
            return
        }
        lastCorrection = nil
        let correction = autocorrectCurrentWord(endingWith: kind)
        defer {
            if let correction { lastCorrection = (correction.typed, correction.corrected, typedEnding(of: kind)) }
        }
        if endsWord(kind) { learnCurrentWord() }
        // Typing on hides the mistake hint; it's checked again at the next sentence end.
        if case .character = kind {
            mistakeTask?.cancel()   // the hint would be hidden by this letter anyway
            if viewState.possibleMistakes != nil { viewState.possibleMistakes = nil }
        }
        defer { if endsSentence(kind) { scheduleMistakeCheck() } }
        switch kind {
        case .character(let character):
            let text = viewState.layer == .letters && viewState.shift != .off
                ? character.uppercased() : character
            if !typeSinhala(text) { editor.insertText(text) }
            lastKeyWasSpace = false
            if viewState.shift == .once { viewState.shift = .off }
            updateAutoShift()

        case .space:
            insertSpace()

        case .delete:
            if !deleteSinhala() { editor.deleteBackward() }
            lastKeyWasSpace = false
            updateAutoShift()

        case .language:
            switchLanguage()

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

    // MARK: - Sinhala and Tamil

    /// The key ends the Sinhala or Tamil word being typed (space, Return, digits,
    /// punctuation…). Shift and delete don't.
    private func endsSinhalaWord(_ kind: KeyKind) -> Bool {
        switch kind {
        case .shift, .delete, .layer: return false
        case .character(let character):
            guard viewState.layer == .letters else { return true }
            return viewState.letters == .english && !SinhalaPhonetic.isWordKey(character)
        default: return true
        }
    }

    private func endSinhalaWord() {
        phoneticWord = ""
        phoneticShown = ""
        wijesekara.reset()
    }

    /// Types a letter in Sinhala or Tamil, if the keys are typing one. False:
    /// type it as it is.
    private func typeSinhala(_ key: String) -> Bool {
        guard viewState.inputLanguage.hasOwnScript, viewState.layer == .letters else { return false }
        switch viewState.letters {
        case .azerty:
            return false
        case .sinhalaKeys:
            let edit = wijesekara.edit(for: key, before: editor.contextBeforeInput)
            removeScalars(edit.remove.unicodeScalars.count)
            editor.insertText(edit.insert)
        case .tamilKeys:
            editor.insertText(TamilKeys.edit(for: key, before: editor.contextBeforeInput).insert)
        case .devanagariKeys:
            editor.insertText(DevanagariKeys.edit(for: key, before: editor.contextBeforeInput).insert)
        case .english:
            guard SinhalaPhonetic.isWordKey(key) else { return false }
            if !phoneticWord.isEmpty, !contextEnds(with: phoneticShown) { endSinhalaWord() }
            phoneticWord += key
            showPhonetic(renderPhonetic(phoneticWord))
        }
        return true
    }

    /// The English letters typed, in the script of the language typing now.
    private func renderPhonetic(_ latin: String) -> String {
        switch viewState.inputLanguage {
        case .tamil: return TamilPhonetic.render(latin)
        case .hindi, .marathi, .nepali:
            guard let script = viewState.inputLanguage.devanagari else { return latin }
            return DevanagariPhonetic.render(latin, language: script)
        case .sinhala, .english, .french: return SinhalaPhonetic.render(latin)
        }
    }

    /// Delete in phonetic Sinhala takes back the last English letter (the
    /// word redraws). False: delete as usual.
    private func deleteSinhala() -> Bool {
        guard viewState.inputLanguage.hasOwnScript else { return false }
        wijesekara.reset()
        guard !phoneticWord.isEmpty, contextEnds(with: phoneticShown) else {
            endSinhalaWord()
            return false
        }
        phoneticWord.removeLast()
        showPhonetic(renderPhonetic(phoneticWord))
        return true
    }

    /// Changes the Sinhala in the field to `new`, touching only the end that differs.
    private func showPhonetic(_ new: String) {
        let old = Array(phoneticShown.unicodeScalars), next = Array(new.unicodeScalars)
        var common = 0
        while common < old.count, common < next.count, old[common] == next[common] { common += 1 }
        removeScalars(old.count - common)
        if common < next.count {
            var added = String.UnicodeScalarView()
            added.append(contentsOf: next[common...])
            editor.insertText(String(added))
        }
        phoneticShown = new
    }

    /// Takes `count` code points off the end. In Sinhala one backspace usually
    /// removes one (a vowel sign, ්, the joiner), but some fields take a whole
    /// letter: the field is checked, and anything taken too many is put back.
    private func removeScalars(_ count: Int) {
        guard count > 0 else { return }
        let original = Array(editor.contextBeforeInput.unicodeScalars)
        let target = max(0, original.count - count)
        editor.deleteBackward()
        var now = editor.contextBeforeInput.unicodeScalars.count
        if now == original.count {
            // This field doesn't report the change right away: one per backspace.
            for _ in 1..<count { editor.deleteBackward() }
            return
        }
        var budget = count - 1
        while now > target, budget > 0 {
            editor.deleteBackward()
            budget -= 1
            now = editor.contextBeforeInput.unicodeScalars.count
        }
        if now < target, target <= original.count {
            var back = String.UnicodeScalarView()
            back.append(contentsOf: original[now..<target])
            editor.insertText(String(back))
        }
    }

    /// The text before the cursor ends with `text` (code point by code point).
    private func contextEnds(with text: String) -> Bool {
        let context = editor.contextBeforeInput.unicodeScalars
        let suffix = text.unicodeScalars
        return context.count >= suffix.count && context.suffix(suffix.count).elementsEqual(suffix)
    }

    /// The language key: English → Sinhala → Tamil → Hindi → French → English (the ones on). Remembered for next time.
    private func switchLanguage() {
        let languages = viewState.inputLanguages
        guard languages.count > 1 else { return }
        let index = languages.firstIndex(of: viewState.inputLanguage) ?? 0
        let next = languages[(index + 1) % languages.count]
        setInputLanguage(next)
        if switchesEngines { AppSettingsStore.shared.keyboardInputLanguage = next }
    }

    private func setInputLanguage(_ language: KeyboardInputLanguage) {
        endSinhalaWord()
        if viewState.inputLanguage != language { viewState.inputLanguage = language }
        suggestedWord = nil
        if viewState.layer == .letters, viewState.shift == .locked, language.hasOwnScript { viewState.shift = .off }
        let swipes = AppSettingsStore.shared.swipeTyping && language == .english
        if viewState.swipes != swipes { viewState.swipes = swipes }
        // The word list (about 2 MB) loads in the background, ready for the first swipe.
        if swipes { Task.detached(priority: .utility) { _ = SwipeDecoder.Lexicon.english } }
        updateAutoShift()
    }

    // MARK: - Swipe typing

    /// Types the word a swipe spelled (the best guess), with a space before it
    /// if needed and one after, like a tapped suggestion; the other guesses
    /// go in the suggestion bar.
    func typeSwiped(_ guesses: [String]) {
        guard !guesses.isEmpty else { return }
        clearFinishedStatus()
        lastCorrection = nil
        mistakeTask?.cancel()
        if viewState.possibleMistakes != nil { viewState.possibleMistakes = nil }
        if let last = editor.contextBeforeInput.last, !last.isWhitespace, !"([{\"“‘/@#".contains(last) {
            editor.insertText(" ")
            updateAutoShift()   // after "Hi." the new word starts a sentence
        }
        let shift = viewState.shift
        let words = guesses.map { Self.shaped($0, shift: shift) }
        editor.insertText(words[0] + " ")
        lastSwipe = (words[0], Array(words.dropFirst()))
        lastKeyWasSpace = false
        updateAutoShift()
        suggestionTask?.cancel()
        suggestedWord = "\u{2}swipe"   // the bar shows the other guesses until the next key
        if viewState.isTypingWord { viewState.isTypingWord = false }
        showSuggestions(Array(words.dropFirst().prefix(2)))
    }

    /// Capitals as the shift key says, and I always ("i'm" → "I'm").
    private static func shaped(_ word: String, shift: ShiftState) -> String {
        if shift == .locked { return word.uppercased() }
        if shift == .once || word == "i" || word.hasPrefix("i'") { return word.prefix(1).uppercased() + word.dropFirst() }
        return word
    }

    /// Right after a swipe (the word and its space): delete takes back the
    /// whole word, space is already there, and . , ! ? ; : go straight after
    /// the word. Other keys type as usual.
    private func keyAfterSwipe(_ kind: KeyKind) -> Bool {
        guard let swipe = lastSwipe else { return false }
        lastSwipe = nil
        guard editor.contextBeforeInput.hasSuffix(swipe.word + " ") else { return false }
        switch kind {
        case .delete:
            for _ in 0...swipe.word.count { editor.deleteBackward() }
        case .space:
            break
        case .character(let mark) where [".", ",", "!", "?", ";", ":"].contains(mark):
            editor.deleteBackward()
            editor.insertText(mark)
        default:
            return false
        }
        clearFinishedStatus()
        lastKeyWasSpace = false
        updateAutoShift()
        updateSuggestions()
        return true
    }

    // MARK: - English on Return

    /// Return turns a message typed in their own language into English, so
    /// there's no tool to open: type, Return, check it, send. Only in
    /// chat-like fields (Return or Send, not Search or Go), when most of the
    /// message isn't English. (Not tied to the onboarding typing language:
    /// people who skipped it, or picked English, type Singlish too.)
    private func convertsOnReturn() -> Bool {
        // Typing Sinhala on the Sinhala keys is on purpose: Return sends it.
        guard switchesEngines, viewState.style == .typingAndAI, viewState.aiLock == nil,
              viewState.inputLanguage == .english,
              AppSettingsStore.shared.aiConsent == .granted,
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
        // Another guess for the word just swiped: swap it in.
        if let swipe = lastSwipe, editor.contextBeforeInput.hasSuffix(swipe.word + " ") {
            for _ in 0...swipe.word.count { editor.deleteBackward() }
            editor.insertText(suggestion + " ")
            let others = swipe.others.filter { $0 != suggestion } + [swipe.word]
            lastSwipe = (suggestion, others)
            showSuggestions(Array(others.prefix(2)))
            updateAutoShift()
            return
        }
        // Phonetic Sinhala offers the word in the English letters typed: it
        // replaces the Sinhala.
        if !phoneticWord.isEmpty, contextEnds(with: phoneticShown) {
            removeScalars(phoneticShown.unicodeScalars.count)
            editor.insertText(suggestion + " ")
            endSinhalaWord()
            lastKeyWasSpace = true
            clearFinishedStatus()
            updateSuggestions()
            return
        }
        let word = WordSuggestions.currentWord(in: editor.contextBeforeInput)
        if suggestion.lowercased() == word.lowercased() { keptWords.insert(word.lowercased()) }
        lastCorrection = nil
        for _ in 0..<word.count { editor.deleteBackward() }
        editor.insertText(suggestion + " ")
        if switchesEngines {
            LearnedWords.shared.learn(suggestion)
            if AppSettingsStore.shared.predictsNextWord {
                NextWords.shared.learn(endingWith: String(editor.contextBeforeInput.dropLast()))
            }
        }
        lastKeyWasSpace = true
        clearFinishedStatus()
        updateAutoShift()
        updateSuggestions()
    }

    /// The text before the cursor (next-letter prediction reads its end).
    var typingContext: String {
        // Phonetic Sinhala: the English letters typed so far (the letter odds
        // are for those, not the Sinhala they became).
        if viewState.typesPhonetically { return phoneticWord }
        return editor.contextBeforeInput
    }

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
        guard viewState.style == .typingAndAI, switchesEngines, viewState.inputLanguage == .english else { return }
        mistakeTask?.cancel()
        mistakeTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(250))
            guard let self, !Task.isCancelled else { return }
            let context = self.editor.contextBeforeInput.trimmingCharacters(in: .whitespacesAndNewlines)
            let body = context.dropLast()   // without the final . ? !
            let start = body.lastIndex(where: { ".?!\n".contains($0) }).map { body.index(after: $0) } ?? body.startIndex
            let sentence = String(body[start...])
            guard let result = try? await self.wordSuggestions.misspellingsWhileTyping(
                in: sentence, isKnown: { LearnedWords.shared.knows($0) }), !Task.isCancelled else { return }
            let mostlyEnglish = result.words >= 3 && Double(result.count) / Double(result.words) <= 0.34
            let issues = mostlyEnglish && result.count > 0 ? result.count : nil
            withAnimation(.easeOut(duration: 0.2)) { self.viewState.possibleMistakes = issues }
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
        guard switchesEngines, viewState.inputLanguage == .english else { return }
        let context = editor.contextBeforeInput
        let word = WordSuggestions.currentWord(in: context)
        if !word.isEmpty { LearnedWords.shared.learn(word) }
        if !word.isEmpty, AppSettingsStore.shared.predictsNextWord { NextWords.shared.learn(endingWith: context) }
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
            if viewState.correction != nil { viewState.correction = nil }
            return
        }
        // Sinhala, Tamil and French: no English suggestions (or autocorrect,
        // which would "fix" French words). Phonetic offers the word
        // in the English letters typed, for English words mixed in ("ok", "bro").
        if viewState.inputLanguage != .english {
            suggestedWord = nil
            suggestionTask?.cancel()
            if viewState.correction != nil { viewState.correction = nil }
            let next = phoneticWord.count > 1 ? [phoneticWord] : []
            if viewState.isTypingWord != !next.isEmpty { viewState.isTypingWord = !next.isEmpty }
            showSuggestions(next)
            return
        }
        let context = editor.contextBeforeInput
        let word = WordSuggestions.currentWord(in: context)
        // Between words the key is the words before the cursor, so the next-word
        // predictions change after every space.
        let previous = word.isEmpty ? NextWords.lastWords(in: context) : nil
        let key = word.isEmpty ? "\u{1}" + (previous?.joined(separator: " ") ?? "") : word
        guard key != suggestedWord else { return }
        suggestedWord = key
        scheduleCorrectionHint(for: word)
        // Changes only at word boundaries, so it doesn't redraw on every key.
        if viewState.isTypingWord != !word.isEmpty { viewState.isTypingWord = !word.isEmpty }
        suggestionTask?.cancel()

        // The user's own words come first and are instant (no spell check).
        let learned = switchesEngines ? LearnedWords.shared.completions(for: word) : []
        if word.isEmpty {
            // After a space: the likely next words (none at a sentence start).
            let predicts = previous != nil && AppSettingsStore.shared.predictsNextWord
            showSuggestions(predicts ? NextWords.shared.predictions(after: context) : [])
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
                guard let next = try? await self.wordSuggestions.suggestionsWhileTyping(
                    for: word, spellingFixes: !romanized && !known),
                      !Task.isCancelled, self.suggestedWord == word else { return }
                if self.suggestionCache.count > 400 { self.suggestionCache.removeAll() }
                self.suggestionCache[word] = next
                self.showSuggestions(Self.merge(learned, next))
            }
        }
    }

    // MARK: - Autocorrect

    /// The last correction, while delete can still take it back: the word as
    /// typed, what it became, and what ended it (" ", "\n", ".").
    private var lastCorrection: (typed: String, corrected: String, ending: String)?
    /// Words put back after a correction, or kept by tapping them: left alone
    /// from then on.
    private var keptWords: Set<String> = []
    private var correctionTask: Task<Void, Never>?

    private var corrector: WordCorrector {
        WordCorrector(typing: KeyboardPersonalization.profile.typing, spelling: wordSuggestions, kept: keptWords)
    }

    /// English letters, the setting on, and a field that allows it (not a
    /// web or email address, or a field that turned autocorrect off).
    private var autocorrects: Bool {
        viewState.style == .typingAndAI && viewState.inputLanguage == .english
            && AppSettingsStore.shared.autocorrects && editor.allowsAutocorrection
    }

    /// Space, Return and . , ! ? ; : finish a word and correct it, like iOS.
    private func correctsWord(_ kind: KeyKind) -> Bool {
        switch kind {
        case .space, .returnKey: return true
        case .character(let character): return [".", ",", "!", "?", ";", ":"].contains(character)
        default: return false
        }
    }

    /// What the key types after the word (for taking a correction back).
    private func typedEnding(of kind: KeyKind) -> String {
        switch kind {
        case .space: return " "
        case .returnKey: return "\n"
        case .character(let character): return character
        default: return ""
        }
    }

    /// Puts the correction in place of the word just finished, before the
    /// key that finished it is typed. Returns what it changed.
    private func autocorrectCurrentWord(endingWith kind: KeyKind) -> (typed: String, corrected: String)? {
        guard correctsWord(kind), autocorrects else { return nil }
        let context = editor.contextBeforeInput
        let word = WordSuggestions.currentWord(in: context)
        guard !word.isEmpty, let corrected = corrector.correction(for: word, after: context),
              corrected != word else { return nil }
        for _ in 0..<word.count { editor.deleteBackward() }   // English letters: one each
        editor.insertText(corrected)
        if viewState.correction != nil { viewState.correction = nil }
        return (word, corrected)
    }

    /// Delete right after a correction puts back what was typed (without the
    /// space), and leaves that word alone from then on.
    private func undoCorrection() -> Bool {
        guard let last = lastCorrection else { return false }
        lastCorrection = nil
        let done = last.corrected + last.ending
        guard editor.contextBeforeInput.hasSuffix(done) else { return false }
        for _ in 0..<done.count { editor.deleteBackward() }
        editor.insertText(last.typed)
        keptWords.insert(last.typed.lowercased())
        if switchesEngines { LearnedWords.shared.learn(last.typed) }
        return true
    }

    /// Shows in the strip what space will change the word to, once typing
    /// pauses (the check uses the spell checker, so never on every key).
    private func scheduleCorrectionHint(for word: String) {
        correctionTask?.cancel()
        if viewState.correction != nil { viewState.correction = nil }
        guard !word.isEmpty, autocorrects else { return }
        correctionTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(160))
            guard let self, !Task.isCancelled else { return }
            let context = self.editor.contextBeforeInput
            guard WordSuggestions.currentWord(in: context) == word,
                  let corrected = self.corrector.correction(for: word, after: context), corrected != word else { return }
            self.viewState.correction = KeyboardCorrection(typed: word, corrected: corrected)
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
        // Sinhala has no capitals (and in phonetic typing a capital is
        // another letter: t ට, T ඨ). French capitalises like English.
        guard !viewState.inputLanguage.hasOwnScript else {
            if viewState.shift != .off { viewState.shift = .off }
            return
        }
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
        // A link isn't a message: don't send it to the AI.
        guard !CopiedLink.isOnlyLink(copied) else {
            if viewState.offersReplyToCopy { markCopyOffered() }
            viewState.replies = .failure(CopiedLinkError.link)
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
        // A link isn't a message: nothing to simplify or translate.
        guard !CopiedLink.isOnlyLink(copied) else {
            if viewState.offersReplyToCopy { markCopyOffered() }
            viewState.simplified = .failure(CopiedLinkError.link)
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
        _ = OwnKeyNotice.take()

        task = Task { [weak self] in
            guard let self else { return }
            do {
                let output = try await service.refine(input, mode: mode, targetLanguage: targetLanguage, source: nil)
                let note = OwnKeyNotice.take()?.message
                if Task.isCancelled { return }
                // Never overwrite text typed while the tool was running.
                guard editor.contextBeforeInput == input else {
                    setFailure(KeyboardError.textChanged)
                    return
                }
                editor.replaceContextBefore(with: output)
                refreshContext()
                updateAutoShift()
                let applied = KeyboardApplied(title: title, original: input, output: output, note: note)
                onApplied?(output)
                withAnimation(.easeOut(duration: 0.2)) { self.viewState.action = .data(.applied(applied)) }
                autoClear(after: note == nil ? 6 : 12, ifStill: applied.id)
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
