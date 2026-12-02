//
//  KeyboardProbeView.swift
//  AiWriter — App (debug builds only)
//
//  Design check: Key Brain's keyboard (Auto theme) right above Apple's own
//  keyboard, so their colors can be compared side by side in the simulator.
//  Launch with KB_KEYBOARD_PROBE=dark (or light).
//

#if DEBUG
import SwiftUI
import UIKit

struct KeyboardProbeView: View {
    let dark: Bool
    @StateObject private var model = KeyboardAppearanceViewModel()
    /// KB_PROBE_REAL=1: the field opens the installed Key Brain keyboard (when
    /// it was the last one used) instead of Apple's, and no preview is drawn.
    private let real = ProcessInfo.processInfo.environment["KB_PROBE_REAL"] != nil

    var body: some View {
        VStack(spacing: 0) {
            ProbeTextField(dark: dark, secure: !real)
                .frame(height: 44)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            if !real {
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
            // KB_KEYBOARD_RUN=improve runs a tool (offline demo AI) to show "applied".
            if let raw = env["KB_KEYBOARD_RUN"], let mode = RefineMode(rawValue: raw) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) { model.previewKeyboard.apply(mode) }
            }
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
            var empty = 0
            for word in text.split(separator: " ") {
                for end in 1...word.count {
                    let prefix = String(word.prefix(end))
                    let start = CFAbsoluteTimeGetCurrent()
                    let result = suggestions.suggestions(for: prefix, spellingFixes: fixes)
                    times.append((CFAbsoluteTimeGetCurrent() - start) * 1000)
                    if result.isEmpty { empty += 1 }
                }
            }
            let sorted = times.sorted()
            print(String(format: "BENCH %@: avg %.2f ms, max %.2f ms, nothing to suggest %d of %d",
                         name, times.reduce(0, +) / Double(times.count), sorted.last ?? 0, empty, times.count))
        }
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
#endif
