//
//  KeyboardProbeView.swift
//  AiWriter — App (debug builds only)
//
//  Design check: KIVO's keyboard (Auto theme) right above Apple's own
//  keyboard, so their colors can be compared side by side in the simulator.
//  Launch with KB_KEYBOARD_PROBE=dark (or light).
//

#if DEBUG
import SwiftUI
import UIKit

struct KeyboardProbeView: View {
    let dark: Bool
    @StateObject private var model = KeyboardAppearanceViewModel()
    /// KB_PROBE_REAL=1: the field opens the installed KIVO keyboard (when
    /// it was the last one used) instead of Apple's, and no preview is drawn.
    private let real = ProcessInfo.processInfo.environment["KB_PROBE_REAL"] != nil

    var body: some View {
        VStack(spacing: 0) {
            ProbeTextField(dark: dark, secure: !real)
                .frame(height: 44)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            if !real {
                // What the keyboard below has typed.
                ProbeTypedText(editor: model.previewEditor, dark: dark)
                KeyboardView(viewModel: model.previewKeyboard)
                    .frame(height: 264)
            }
            Spacer(minLength: 0)
        }
        .background(dark ? Color.black : Color.white)
        .preferredColorScheme(dark ? .dark : .light)
        .onAppear {
            let env = ProcessInfo.processInfo.environment
            // KB_QUICK_TOOLS=improve,reply,friendly sets the strip's tools.
            if let raw = env["KB_QUICK_TOOLS"] {
                var profile = AppSettingsStore.shared.userProfile
                profile.quickTools = raw.split(separator: ",").compactMap { QuickTool(rawValue: String($0)) }
                AppSettingsStore.shared.userProfile = profile
            }
            // KB_BENCH_SUGGESTIONS=1 times word suggestions, letter by letter, for
            // English and romanized words (printed to the console).
            if env["KB_BENCH_SUGGESTIONS"] != nil { SuggestionBenchmark.run() }
            // KB_PROBE_TEXT="mama kohomad" puts text before the cursor (mid-word strip).
            // KB_PROBE_SELECT="kohomad" also selects the end of it (Cut / Copy / Paste),
            // and KB_PROBE_CLIPBOARD="…" puts text on the preview's own clipboard.
            model.previewEditor.selection = env["KB_PROBE_SELECT"]
            model.previewEditor.clipboard = env["KB_PROBE_CLIPBOARD"]
            if let text = env["KB_PROBE_TEXT"] {
                model.previewEditor.text = text
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { model.previewKeyboard.refreshContext() }
            }
            // KB_SIMPLIFY_DEMO=1 shows a sample Simplify result (a long message).
            if env["KB_SIMPLIFY_DEMO"] != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    let text = """
                    They can't pay you yet. They will pay after they check the unpaid invoices.
                    • They need some documents from you first.
                    • Once they get them, they will send the payment.
                    • The quarterly audit might slow this down a bit.
                    • Nothing you need to do today except send the documents.
                    """
                    model.previewKeyboard.viewState.simplified = .data(KeyboardSimplified(message: "…", text: text))
                }
            }
            // KB_OFFER_REPLY=1 shows the "Reply to copied message" offer.
            if env["KB_OFFER_REPLY"] != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    model.previewKeyboard.viewState.offersReplyToCopy = true
                }
            }
            // KB_MISTAKES=2 shows the "possible mistakes" hint.
            if let raw = env["KB_MISTAKES"], let count = Int(raw) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { model.previewKeyboard.viewState.possibleMistakes = count }
            }
            // KB_EMOJI=1 opens the emoji panel.
            if env["KB_EMOJI"] != nil { model.previewKeyboard.tap(.emoji) }
            // KB_KEYBOARD_THEME=violet (etc.) tries another theme.
            AppSettingsStore.shared.keyboardTheme = env["KB_KEYBOARD_THEME"].flatMap(KeyboardTheme.init(rawValue:)) ?? .auto
            // KB_KEYBOARD_STYLE=ai shows the AI-only layout.
            AppSettingsStore.shared.keyboardStyle = env["KB_KEYBOARD_STYLE"] == "ai" ? .aiOnly : .typingAndAI
            model.previewEditor.prefersDarkKeyboard = dark
            model.previewKeyboard.reloadSettings()
            // KB_KEYBOARD_CATEGORY=tone (or reply) opens that tab.
            if let category = env["KB_KEYBOARD_CATEGORY"].flatMap(KeyboardCategory.init(rawValue:)) {
                model.previewKeyboard.select(category)
            }
            // KB_PROBE_ENGINES=keybrain (gemini, openai) shows the AI choice in the
            // panel with that AI chosen, KB_PROBE_ENGINES_OPEN=1 its open list. No keys needed.
            if let raw = env["KB_PROBE_ENGINES"] {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    model.previewKeyboard.openPanel()
                    let engines: [(AIEngine, String, String)] = [(.keyBrain, "KIVO AI", "Included with KIVO"),
                                                                 (.own(.gemini), "Gemini", "sample-model"),
                                                                 (.own(.openAI), "ChatGPT", "sample-model")]
                    model.previewKeyboard.viewState.engines = .data(KeyboardEngines(options: engines.map {
                        KeyboardEngineOption(engine: $0.0, title: $0.1, detail: $0.2, isSelected: $0.0.storedValue == raw)
                    }))
                    model.previewKeyboard.viewState.isEnginePickerOpen = env["KB_PROBE_ENGINES_OPEN"] != nil
                }
            }
            // KB_PROBE_STATUS=loading,done,failure,reply,simplify holds that state open
            // (with KB_PROBE_PANEL=1, in the AI panel).
            if let status = env["KB_PROBE_STATUS"] {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    if env["KB_PROBE_PANEL"] != nil { model.previewKeyboard.openPanel() }
                    showSample(status)
                }
            }
            // KB_KEYBOARD_RUN=improve runs a tool (offline demo AI) to show "applied".
            if let raw = env["KB_KEYBOARD_RUN"], let mode = RefineMode(rawValue: raw) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { model.previewKeyboard.apply(mode) }
            }
        }
    }

    private func showSample(_ status: String) {
        let keyboard = model.previewKeyboard
        let message = "Can you send me the report before lunch?"
        switch status {
        case "loading": keyboard.viewState.action = .loading(.improve)
        case "done": keyboard.viewState.action = .data(.applied(KeyboardApplied(title: "Improve", original: "a", output: "b")))
        case "failure": keyboard.viewState.action = .failure(APIError.transport(URLError(.notConnectedToInternet)))
        case "reply":
            keyboard.select(.reply)
            keyboard.viewState.replies = .loading(message: message)
        case "simplify":
            keyboard.openPanel()
            keyboard.select(.reply)
            keyboard.viewState.simplified = .loading(message: message)
        default: break
        }
    }
}

/// Times WordSuggestions the way typing calls it: every prefix of each word.
@MainActor
enum SuggestionBenchmark {
    static func run() {
        let suggestions = WordSuggestions()
        _ = suggestions.suggestions(for: "warm")   // load the dictionary first
        let sets: [(String, String, Bool)] = [
            ("English", "tomorrow meeting please office report thanks", true),
            ("Romanized, with spelling fixes", "karanawa heta gedara yanawa kohomada puluwan", true),
            ("Romanized, completions only", "karanawa heta gedara yanawa kohomada puluwan", false),
        ]
        for (name, text, fixes) in sets {
            var times: [Double] = []
            var longestSteps: [Double] = []
            var empty = 0
            for word in text.split(separator: " ") {
                for end in 1...word.count {
                    let prefix = String(word.prefix(end))
                    let start = CFAbsoluteTimeGetCurrent()
                    let result = suggestions.suggestions(for: prefix, spellingFixes: fixes)
                    times.append((CFAbsoluteTimeGetCurrent() - start) * 1000)
                    longestSteps.append(suggestions.stepTimes(for: prefix, spellingFixes: fixes).max() ?? 0)
                    if result.isEmpty { empty += 1 }
                }
            }
            let sorted = times.sorted()
            print(String(format: "BENCH %@: avg %.2f ms, max %.2f ms, nothing to suggest %d of %d",
                         name, times.reduce(0, +) / Double(times.count), sorted.last ?? 0, empty, times.count))
            // What a waiting key can be held up by now: the longest single step.
            print(String(format: "BENCH %@ in steps: longest step avg %.2f ms, max %.2f ms",
                         name, longestSteps.reduce(0, +) / Double(longestSteps.count), longestSteps.max() ?? 0))
        }
        // The stepped version must suggest exactly what the one-go version does.
        Task {
            var checked = 0, different = 0
            for (_, text, fixes) in sets {
                for word in text.split(separator: " ") {
                    for end in 1...word.count {
                        let prefix = String(word.prefix(end))
                        let stepped = try? await suggestions.suggestionsWhileTyping(for: prefix, spellingFixes: fixes)
                        checked += 1
                        if stepped != suggestions.suggestions(for: prefix, spellingFixes: fixes) { different += 1 }
                    }
                }
            }
            print("BENCH same suggestions: \(checked - different) of \(checked)")
        }
    }
}

/// Autocorrect on sample typos (KB_AUTOCORRECT_TEST=1). Uses a throwaway
/// word store, so the user's learned words aren't touched.
@MainActor
enum AutocorrectCheck {
    static func run() {
        let suite = "autocorrect-check"
        let store = UserDefaults(suiteName: suite)!
        store.removePersistentDomain(forName: suite)
        let learned = LearnedWords(defaults: store)
        for _ in 0..<4 { learned.learn("zorbaxa") }   // a word of their own
        let spelling = WordSuggestions()
        var passed = 0, failed = 0
        func check(_ typing: TypingLanguage?, _ word: String, _ expected: String?, after context: String? = nil) {
            let corrector = WordCorrector(typing: typing, spelling: spelling, kept: [], learned: learned)
            let result = corrector.correction(for: word, after: context ?? word)
            if result == expected { passed += 1 } else {
                failed += 1
                print("AUTOCORRECT FAIL \(typing?.rawValue ?? "none") \(word): got \(result ?? "nil"), expected \(expected ?? "nil")")
            }
        }
        // Singlish: a missing or swapped letter is put back…
        check(.sinhala, "yanwa", "yanawa")
        check(.sinhala, "kohmada", "kohomada")
        check(.sinhala, "gedra", "gedara")
        check(.sinhala, "mchan", "machan")
        check(.sinhala, "Yanwa", "Yanawa")
        check(.sinhala, "zorbxa", "zorbaxa")            // their own word
        // …but real words and other spellings stay.
        for word in ["heta", "hari", "hondai", "yanava", "hair", "mama", "office", "hello", "ok"] {
            check(.sinhala, word, nil)
        }
        check(.sinhala, "iPhne", nil)                    // a name
        check(.sinhala, "yanwa", nil, after: "write to abc@yanwa")   // an address
        // English typing: iOS's dictionary, one slip away.
        check(.english, "teh", "the")
        check(.english, "becuase", "because")
        check(.english, "meetng", "meeting")
        check(.english, "hello", nil)
        // No answer from onboarding: only their own words.
        check(nil, "teh", nil)
        check(nil, "zorbxa", "zorbaxa")
        print("AUTOCORRECT words: \(passed) passed, \(failed) failed")

        // The keyboard itself: type, space corrects, delete takes it back.
        let editor = PreviewTextEditor()
        let keyboard = KeyboardViewModel(editor: editor, enforcesSubscription: false, switchesEngines: false)
        for _ in KeyboardInputLanguage.allCases where keyboard.viewState.inputLanguage != .english { keyboard.tap(.language("")) }
        func type(_ text: String) {
            for character in text {
                keyboard.tap(character == " " ? .space : .character(String(character).lowercased()))
            }
        }
        let typing = KeyboardPersonalization.profile.typing?.rawValue ?? "none"
        type("mama yanwa ")
        let corrected = editor.text
        keyboard.tap(.delete)
        let undone = editor.text
        type(" ")
        let kept = editor.text
        print("AUTOCORRECT keyboard (typing: \(typing)): after space \"\(corrected)\", after delete \"\(undone)\", then space \"\(kept)\"")
        store.removePersistentDomain(forName: suite)
    }
}

/// A text field that opens Apple's keyboard (light or dark) straight away.
private struct ProbeTextField: UIViewRepresentable {
    let dark: Bool
    var secure = true

    func makeUIView(context: Context) -> UITextField {
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.placeholder = "Apple keyboard below"
        field.keyboardAppearance = dark ? .dark : .light
        // iOS always uses its own keyboard for password fields.
        field.isSecureTextEntry = secure
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { field.becomeFirstResponder() }
        return field
    }

    func updateUIView(_ field: UITextField, context: Context) {}
}
/// The preview keyboard's text, last line, so a typing test can be seen.
private struct ProbeTypedText: View {
    @ObservedObject var editor: PreviewTextEditor
    let dark: Bool

    var body: some View {
        Text(verbatim: editor.text.isEmpty ? " " : editor.text + "|")
            .font(.body.monospaced())
            .foregroundStyle(dark ? .white : .black)
            .lineLimit(3)
            .truncationMode(.head)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
            .accessibilityIdentifier("probe.typed")
    }
}

#endif
