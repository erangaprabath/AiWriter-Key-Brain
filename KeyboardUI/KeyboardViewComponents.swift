//
//  KeyboardViewComponents.swift
//  KeyboardUI (shared)
//

import SwiftUI

// MARK: - Typing keyboard (quick strip + keys)

struct KeyboardTypingView: View {
    let layer: KeyboardLayer
    let shift: ShiftState
    let showsGlobeKey: Bool
    let returnKeyTitle: String
    let action: KeyboardActionState
    let suggestions: [String]
    var isTypingWord = false
    /// The user's own key in use ("Gemini"), named while a tool runs.
    let engineName: String?
    let canSwitchEngine: Bool
    /// Something new was copied: offer "Reply to copied message".
    let offersReplyToCopy: Bool
    let onKey: (KeyKind) -> Void
    let onSuggestion: (String) -> Void
    let onMoveCursor: (Int) -> Void
    var onDeleteWord: () -> Void = {}
    var typingContext: () -> String = { "" }
    let onApply: (RefineMode) -> Void
    let onUndo: () -> Void
    let onCancel: () -> Void
    let onClearStatus: () -> Void
    let onOpenPanel: () -> Void
    let onOpenEngines: () -> Void
    let onReplyToCopy: () -> Void
    let onDismissReplyToCopy: () -> Void
    /// Simplify the copied message (the offer's second button, the quick tool).
    var onSimplifyCopy: () -> Void = {}
    /// Translate the copied message into their language.
    var onTranslateCopy: () -> Void = {}
    /// Reply suggestions can be made; without them the offer is just Simplify.
    var repliesAvailable = true
    /// Spelling mistakes in the sentence just finished (strip offers Fix).
    var possibleMistakes: Int? = nil
    var onFixMistakes: () -> Void = {}
    var onDismissMistakes: () -> Void = {}
    var showsEmoji = false
    var recentEmoji: [String] = []
    var onEmoji: (String) -> Void = { _ in }
    var onCloseEmoji: () -> Void = {}

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 0) {
                KeyboardQuickStrip(
                    action: action,
                    suggestions: suggestions,
                    isTypingWord: isTypingWord,
                    engineName: engineName,
                    canSwitchEngine: canSwitchEngine,
                    offersReplyToCopy: offersReplyToCopy,
                    onSuggestion: onSuggestion,
                    onApply: onApply,
                    onUndo: onUndo,
                    onCancel: onCancel,
                    onClearStatus: onClearStatus,
                    onSwitchEngine: onOpenEngines,
                    onReplyToCopy: onReplyToCopy,
                    onDismissReplyToCopy: onDismissReplyToCopy,
                    onSimplifyCopy: onSimplifyCopy,
                    onTranslateCopy: onTranslateCopy,
                    repliesAvailable: repliesAvailable,
                    possibleMistakes: possibleMistakes,
                    onFixMistakes: onFixMistakes,
                    onDismissMistakes: onDismissMistakes
                )
                KeyboardSideTab(action: onOpenPanel,
                                onLongPress: canSwitchEngine ? onOpenEngines : nil)
            }
            .frame(height: 44)

            if showsEmoji {
                KeyboardEmojiView(recent: recentEmoji, onEmoji: onEmoji,
                                  onDelete: { onKey(.delete) }, onClose: onCloseEmoji)
                    .frame(height: KeyboardKeysView.keyHeight * 4 + 11 * 3)
                    .padding(.horizontal, 4)
            } else {
                KeyboardKeysView(
                    rows: KeyboardLayout.rows(for: layer, showsGlobe: showsGlobeKey),
                    layer: layer,
                    shift: shift,
                    returnKeyTitle: returnKeyTitle,
                    onKey: onKey,
                    onMoveCursor: onMoveCursor,
                    onDeleteWord: onDeleteWord,
                    context: typingContext
                )
                .padding(.horizontal, 4)
            }
        }
        .padding(.top, 4)
        .padding(.bottom, 6)
    }
}

// MARK: - Quick strip (loading / data / failure)

/// One-tap tools that rewrite the field in place. While a tool runs the strip
/// shows progress; afterwards it offers Undo. No scrolling, so nothing is
/// clipped or blurred at the edges.
struct KeyboardQuickStrip: View {
    let action: KeyboardActionState
    let suggestions: [String]
    var isTypingWord = false
    let engineName: String?
    let canSwitchEngine: Bool
    let offersReplyToCopy: Bool
    let onSuggestion: (String) -> Void
    let onApply: (RefineMode) -> Void
    let onUndo: () -> Void
    let onCancel: () -> Void
    let onClearStatus: () -> Void
    let onSwitchEngine: () -> Void
    let onReplyToCopy: () -> Void
    let onDismissReplyToCopy: () -> Void
    /// Simplify the copied message (the offer's second button, the quick tool).
    var onSimplifyCopy: () -> Void = {}
    /// Translate the copied message into their language.
    var onTranslateCopy: () -> Void = {}
    /// Reply suggestions can be made; without them the offer is just Simplify.
    var repliesAvailable = true
    /// Spelling mistakes in the sentence just finished (strip offers Fix).
    var possibleMistakes: Int? = nil
    var onFixMistakes: () -> Void = {}
    var onDismissMistakes: () -> Void = {}

    var body: some View {
        Group {
            switch action {
            case .loading(let mode):
                KeyboardStripLoadingView(mode: mode, engineName: engineName, onCancel: onCancel)
            case .data(.idle):
                // Mid-word the suggestions layout stays put even with nothing to
                // suggest (common for romanized words), so the strip doesn't
                // flicker between it and the tools on every letter.
                if suggestions.isEmpty && !isTypingWord && offersReplyToCopy {
                    KeyboardStripReplyOfferView(repliesAvailable: repliesAvailable, onReply: onReplyToCopy,
                                                onSimplify: onSimplifyCopy, onTranslate: onTranslateCopy,
                                                onDismiss: onDismissReplyToCopy)
                } else if suggestions.isEmpty && !isTypingWord, let possibleMistakes {
                    KeyboardStripMistakesView(count: possibleMistakes, onFix: onFixMistakes, onDismiss: onDismissMistakes)
                } else if suggestions.isEmpty && !isTypingWord {
                    KeyboardStripChipsView(onApply: onApply, onReplyTool: onReplyToCopy, onSimplifyTool: onSimplifyCopy,
                                           onTranslateTool: onTranslateCopy)
                } else {
                    // Mid-word: suggestions and the tools share the strip, so the
                    // tools never need a space to come back.
                    HStack(spacing: 6) {
                        KeyboardStripSuggestionsView(suggestions: suggestions, onSelect: onSuggestion)
                        Rectangle()
                            .fill(Color.secondary.opacity(0.25))
                            .frame(width: 1, height: 26)
                        KeyboardStripToolIcons(onApply: onApply,
                                               onReply: offersReplyToCopy && repliesAvailable ? onReplyToCopy : nil,
                                               onReplyTool: onReplyToCopy, onSimplifyTool: onSimplifyCopy,
                                               onTranslateTool: onTranslateCopy)
                    }
                }
            case .data(.applied(let applied)):
                KeyboardStripAppliedView(applied: applied, onUndo: onUndo, onClose: onClearStatus)
            case .failure(let error):
                KeyboardStripFailureView(error: error,
                                         onSwitch: canSwitchEngine && error is OwnKeyError ? onSwitchEngine : nil,
                                         onClose: onClearStatus)
            }
        }
        .padding(.horizontal, 6)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .transition(.opacity)
    }
}

/// Suggestion slots: the best match (bold) and one more.
private struct KeyboardStripSuggestionsView: View {
    @Environment(\.keyboardPalette) private var palette
    let suggestions: [String]
    let onSelect: (String) -> Void

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(suggestions.enumerated()), id: \.offset) { index, suggestion in
                if index > 0 {
                    Rectangle()
                        .fill(palette.keyEdge.opacity(0.6))
                        .frame(width: 1, height: 24)
                }
                Button { onSelect(suggestion) } label: {
                    Text(suggestion)
                        .font(.system(size: 16, weight: index == 0 ? .semibold : .regular))
                        .foregroundStyle(palette.keyText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(suggestion)
            }
        }
        // Holds its width when empty, so the tool icons don't jump.
        .frame(maxWidth: .infinity)
    }
}

/// The quick tools as compact icon buttons (same icons and order as the chips).
private struct KeyboardStripToolIcons: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let onApply: (RefineMode) -> Void
    /// Set when something new was copied: a Reply icon comes first.
    var onReply: (() -> Void)? = nil
    /// Reply as one of the quick tools.
    let onReplyTool: () -> Void
    var onSimplifyTool: () -> Void = {}
    var onTranslateTool: () -> Void = {}

    private var tools: [QuickTool] { KeyboardViewModel.quickTools }

    var body: some View {
        HStack(spacing: 4) {
            // No second Reply button when Reply is already a quick tool.
            if let onReply, !tools.contains(.reply) {
                Button(action: onReply) {
                    Image(systemName: "arrowshape.turn.up.left.fill")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(palette.onAccent)
                        .frame(width: 40, height: 34)
                        .background(palette.accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel("Reply to copied message")
            }
            ForEach(tools) { tool in
                Button { run(tool) } label: {
                    ToolIconOrLock(tool: tool, isLocked: isLocked, size: 20)
                        .frame(width: 40, height: 34)
                        .background(palette.keyFace, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .stroke(palette.keyEdge.opacity(0.35), lineWidth: 0.5))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(KeyboardQuickToolLabel.make(tool))
            }
        }
        .fixedSize()
    }

    private func run(_ tool: QuickTool) {
        switch tool {
        case .mode(let mode): onApply(mode)
        case .reply: onReplyTool()
        case .simplifyMessage: onSimplifyTool()
        case .translateMessage: onTranslateTool()
        }
    }
}

private struct KeyboardStripChipsView: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let onApply: (RefineMode) -> Void
    /// Reply as one of the quick tools: suggestions for the copied message.
    let onReplyTool: () -> Void
    /// Simplify as one of the quick tools: the copied message in simple words.
    var onSimplifyTool: () -> Void = {}
    var onTranslateTool: () -> Void = {}

    var body: some View {
        HStack(spacing: 6) {
            ForEach(KeyboardViewModel.quickTools) { tool in
                Button { run(tool) } label: {
                    HStack(spacing: 5) {
                        ToolIconOrLock(tool: tool, isLocked: isLocked, size: 17)
                        Text(tool.shortTitle)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.keyText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                    }
                    .padding(.horizontal, 8)
                    .frame(maxWidth: .infinity)
                    .frame(height: 34)
                    .background(palette.keyFace, in: Capsule())
                    .overlay(Capsule().stroke(palette.keyEdge.opacity(0.35), lineWidth: 0.5))
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(KeyboardQuickToolLabel.make(tool))
            }
        }
    }

    private func run(_ tool: QuickTool) {
        switch tool {
        case .mode(let mode): onApply(mode)
        case .reply: onReplyTool()
        case .simplifyMessage: onSimplifyTool()
        case .translateMessage: onTranslateTool()
        }
    }
}

/// What VoiceOver says for a quick tool on the strip.
enum KeyboardQuickToolLabel {
    static func make(_ tool: QuickTool) -> String {
        switch tool {
        case .reply: return String(localized: "Reply to copied message")
        case .simplifyMessage: return String(localized: "Simplify copied message",
                                             comment: "Keyboard button: show the copied message in plain, simple words")
        case .translateMessage: return String(localized: "Translate copied message",
                                              comment: "Keyboard button: show the copied message in the user's language")
        case .mode: return tool.title
        }
    }
}

/// Shown after the user copies something (a message they got): Reply gets
/// suggested replies, Simplify shows it in plain words. Without reply
/// suggestions it's just "Simplify copied message".
private struct KeyboardStripReplyOfferView: View {
    let repliesAvailable: Bool
    let onReply: () -> Void
    let onSimplify: () -> Void
    var onTranslate: () -> Void = {}
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            if repliesAvailable {
                KeyboardCopyOfferButton(tool: .reply, title: String(localized: "Reply", comment: "Keyboard panel tab: reply suggestions"),
                                        isFilled: true, isCompact: true,
                                        hint: String(localized: "Suggests replies to the message you copied"),
                                        action: onReply)
            }
            KeyboardCopyOfferButton(tool: .simplifyMessage, title: RefineMode.simplify.title,
                                    isFilled: true, isCompact: true,
                                    hint: String(localized: "Shows the message you copied in plain, simple words"),
                                    action: onSimplify)
            KeyboardCopyOfferButton(tool: .translateMessage, title: RefineMode.translate.title,
                                    isFilled: true, isCompact: true,
                                    hint: String(localized: "Shows the message you copied in your language"),
                                    action: onTranslate)
            KeyboardStripCloseButton(label: String(localized: "Not now"), action: onDismiss)
        }
    }
}

/// One button of the copied-message offer: filled (the app's Reply color)
/// or plain like a key.
private struct KeyboardCopyOfferButton: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let tool: QuickTool
    let title: String
    let isFilled: Bool
    /// Three side by side: tighter, so each name fits.
    var isCompact = false
    let hint: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: isCompact ? 4 : 7) {
                Group {
                    if isLocked {
                        Image(systemName: "lock.fill").font(.system(size: 12, weight: .semibold))
                    } else {
                        QuickToolIcon(tool: tool, size: 18, color: isFilled ? .white : nil)
                    }
                }
                .frame(width: 20, height: 20)
                Text(title)
                    .font(.system(size: 14, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .foregroundStyle(isFilled ? .white : palette.keyText)
            .padding(.horizontal, isCompact ? 8 : 12)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background(isFilled ? AnyShapeStyle(KeyboardReplyFill.gradient(dark: palette.isDark)) : AnyShapeStyle(palette.keyFace),
                        in: Capsule())
            .overlay(Capsule().stroke(isFilled ? Color.white.opacity(0.12) : palette.keyEdge.opacity(0.35),
                                      lineWidth: isFilled ? 1 : 0.5))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityHint(hint)
    }
}

/// "2 possible mistakes · Fix": after a sentence the dictionary flagged.
private struct KeyboardStripMistakesView: View {
    @Environment(\.keyboardPalette) private var palette
    let count: Int
    let onFix: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            ToolIcon(mode: .grammar, size: 20)
            Text(count == 1
                 ? String(localized: "1 possible mistake", comment: "Keyboard strip after a sentence with one misspelled word")
                 : String(localized: "\(count) possible mistakes", comment: "Keyboard strip after a sentence; the number is 2 or more"))
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.keyText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Spacer(minLength: 4)
            Button(action: onFix) {
                Text("Fix", comment: "Keyboard button: fix the possible mistakes (runs Fix Grammar)")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .frame(height: 34)
                    .background(KeyboardReplyFill.gradient(dark: palette.isDark), in: Capsule())
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(KeyPressStyle())
            .accessibilityHint(String(localized: "Fixes spelling and grammar in your text"))
            KeyboardStripCloseButton(label: String(localized: "Dismiss"), action: onDismiss)
        }
        .padding(.leading, 6)
        .accessibilityElement(children: .contain)
    }
}

/// The round ✕ at the end of the strip (reply offer, Undo, errors).
private struct KeyboardStripCloseButton: View {
    @Environment(\.keyboardPalette) private var palette
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(palette.textSecondary)
                .frame(width: 30, height: 30)
                .background(palette.keyFace, in: Circle())
                .frame(width: 40, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(label)
    }
}

private struct KeyboardStripLoadingView: View {
    @Environment(\.keyboardPalette) private var palette
    let mode: RefineMode
    let engineName: String?
    let onCancel: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            ProgressView().controlSize(.small).tint(palette.accentIcon)
            Text(KeyboardProgressText.make(mode: mode, engineName: engineName))
                .minimumScaleFactor(0.85)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.keyText)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button("Cancel", action: onCancel)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(palette.textSecondary)
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.leading, 6)
        .accessibilityElement(children: .combine)
    }
}

private struct KeyboardStripAppliedView: View {
    @Environment(\.keyboardPalette) private var palette
    let applied: KeyboardApplied
    let onUndo: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 15))
                .foregroundStyle(palette.success)
            Text("\(applied.title) applied", comment: "Keyboard status after a tool changed the text, e.g. 'Improve applied' or 'Reply applied'")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.keyText)
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Spacer(minLength: 4)
            Button(action: onUndo) {
                Label("Undo", systemImage: "arrow.uturn.backward")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.onAccent)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(palette.accent, in: Capsule())
                    .frame(minHeight: 44)
            }
            .buttonStyle(KeyPressStyle())
            KeyboardStripCloseButton(label: String(localized: "Dismiss"), action: onClose)
        }
        .padding(.leading, 6)
    }
}

private struct KeyboardStripFailureView: View {
    @Environment(\.keyboardPalette) private var palette
    let error: Error
    /// Set when the error came from the user's own key and there is another
    /// option to switch to.
    let onSwitch: (() -> Void)?
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .font(.system(size: 15))
                .foregroundStyle(palette.danger)
            Text(KeyboardErrorText.make(error))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(palette.keyText)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 4)
            if let onSwitch {
                Button(action: onSwitch) {
                    Text("Switch", comment: "Button after an error with the user's own AI key: choose another AI (e.g. Key Brain AI)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.onAccent)
                        .padding(.horizontal, 12)
                        .frame(height: 32)
                        .background(palette.accent, in: Capsule())
                        .fixedSize()
                        .frame(minHeight: 44)
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel("Switch AI")
            }
            KeyboardStripCloseButton(label: String(localized: "Dismiss"), action: onClose)
        }
        .padding(.leading, 6)
    }
}

/// The ✦ button at the right end of the strip that slides the AI panel in.
/// Long-press goes straight to the "AI tools use" list (when there is a choice).
struct KeyboardSideTab: View {
    @Environment(\.keyboardPalette) private var palette
    let action: () -> Void
    var onLongPress: (() -> Void)? = nil

    /// Counts long presses, for the haptic tap.
    @State private var longPresses = 0

    var body: some View {
        // The tap that ends a long press also runs `action`; that's harmless,
        // as opening the panel leaves the "AI tools use" list open.
        Button(action: action) {
            HStack(spacing: 2) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 10, weight: .bold))
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .semibold))
            }
            .foregroundStyle(palette.sideTabIcon)
            .frame(width: 50, height: 36)
            .background(palette.sideTabFill, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
        .simultaneousGesture(
            LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                guard let onLongPress else { return }
                longPresses += 1
                onLongPress()
            },
            including: onLongPress == nil ? .subviews : .all
        )
        .sensoryFeedback(.impact(weight: .medium), trigger: longPresses)
        // Inset like the keys, so it never runs past the keyboard's rounded edge.
        .padding(.trailing, 6)
        .accessibilityLabel("More AI tools")
        .accessibilityAction(named: "Choose AI") { onLongPress?() }
    }
}

/// Errors from the user's own key use their short form in the keyboard.
enum KeyboardErrorText {
    static func make(_ error: Error) -> String {
        (error as? OwnKeyError)?.shortMessage ?? error.localizedDescription
    }
}

/// "Improving…", or "Improving with Gemini…" when the user's own key is in use.
enum KeyboardProgressText {
    static func make(mode: RefineMode, engineName: String?) -> String {
        guard let engineName else {
            return String(localized: "\(mode.progressTitle)…",
                          comment: "Keyboard progress while an AI tool runs, e.g. 'Improving…'")
        }
        return String(localized: "\(mode.progressTitle) with \(engineName)…",
                      comment: "Keyboard progress while an AI tool runs on the user's own key, e.g. 'Improving with Gemini…'. The second value is an AI brand name")
    }
}

/// The return key's caption in the user's language. `returnKeyTitle` stays
/// the English id ("return", "send"…) because the key's colour compares it.
enum KeyboardReturnKeyText {
    static func make(_ returnKeyTitle: String) -> String {
        switch returnKeyTitle {
        case "go":       return String(localized: "go", comment: "Return key caption when the field's action is Go (like the iOS keyboard)")
        case "search":   return String(localized: "search", comment: "Return key caption in a search field (like the iOS keyboard)")
        case "join":     return String(localized: "join", comment: "Return key caption when the field's action is Join, e.g. a Wi-Fi network (like the iOS keyboard)")
        case "next":     return String(localized: "next", comment: "Return key caption that moves to the next field (like the iOS keyboard)")
        case "route":    return String(localized: "route", comment: "Return key caption in a maps field, gets directions (like the iOS keyboard)")
        case "send":     return String(localized: "send", comment: "Return key caption in a messaging field (like the iOS keyboard)")
        case "done":     return String(localized: "done", comment: "Return key caption that finishes editing (like the iOS keyboard)")
        case "continue": return String(localized: "continue", comment: "Return key caption when the field's action is Continue (like the iOS keyboard)")
        case "return":   return String(localized: "return", comment: "Caption of the keyboard's default return key (like the iOS keyboard)")
        default:         return returnKeyTitle
        }
    }
}

// MARK: - Keys

struct KeyboardKeysView: View {
    let rows: [KeyboardRow]
    let layer: KeyboardLayer
    let shift: ShiftState
    let returnKeyTitle: String
    let onKey: (KeyKind) -> Void
    let onMoveCursor: (Int) -> Void
    var onDeleteWord: () -> Void = {}
    /// The text before the cursor (for next-letter prediction).
    var context: () -> String = { "" }

    static let keyHeight: CGFloat = 42
    private let keyGap: CGFloat = 6
    private let rowGap: CGFloat = 11

    /// Keys held down right now (drawn pressed, letters show their preview).
    @State private var pressed: Set<String> = []
    @State private var cursorMode = false

    var body: some View {
        GeometryReader { geo in
            let frames = keyFrames(width: geo.size.width)
            ZStack(alignment: .topLeading) {
                ForEach(frames, id: \.key.id) { frame in
                    KeyCapView(
                        key: frame.key,
                        width: frame.rect.width,
                        layer: layer,
                        shift: shift,
                        returnKeyTitle: returnKeyTitle,
                        isPressed: pressed.contains(frame.key.id),
                        cursorMode: cursorMode,
                        onKey: onKey
                    )
                    .equatable()
                    .offset(x: frame.rect.minX, y: frame.rect.minY)
                    .zIndex(pressed.contains(frame.key.id) ? 1 : 0)   // the preview sits above other keys
                }
                // Every touch goes through here (see KeyTouchSurface).
                KeyTouchSurface(frames: frames, onKey: onKey, onMoveCursor: onMoveCursor,
                                onDeleteWord: onDeleteWord,
                                letterModel: LetterModel.forTyping(KeyboardPersonalization.profile.typing),
                                context: context) { keys, cursor in
                    pressed = keys
                    if cursor != cursorMode { cursorMode = cursor }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .zIndex(2)
            }
        }
        .frame(height: Self.keyHeight * 4 + rowGap * 3)
        // The touch layer plays the haptic when the trackpad starts.
        .animation(.easeOut(duration: 0.15), value: cursorMode)
    }

    /// Where each key sits: rows top to bottom, keys sized by their weight,
    /// the home row inset by half a key on each side.
    private func keyFrames(width: CGFloat) -> [KeyFrame] {
        var frames: [KeyFrame] = []
        for (rowIndex, row) in rows.enumerated() {
            let weights = row.keys.map(\.weight).reduce(0, +) + row.inset * 2
            let unit = (width - CGFloat(row.keys.count - 1) * keyGap) / CGFloat(weights)
            var x = unit * CGFloat(row.inset)
            let y = CGFloat(rowIndex) * (Self.keyHeight + rowGap)
            for key in row.keys {
                let keyWidth = unit * CGFloat(key.weight)
                frames.append(KeyFrame(key: key, rect: CGRect(x: x, y: y, width: keyWidth, height: Self.keyHeight)))
                x += keyWidth + keyGap
            }
        }
        return frames
    }
}

/// Equatable (ignoring the callback), so a key press redraws only the keys
/// that change, not all of them.
struct KeyCapView: View, Equatable {
    @Environment(\.keyboardPalette) private var palette
    let key: KeyboardKey
    let width: CGFloat
    let layer: KeyboardLayer
    let shift: ShiftState
    let returnKeyTitle: String
    let isPressed: Bool
    let cursorMode: Bool
    /// For VoiceOver; touches come through KeyTouchSurface.
    let onKey: (KeyKind) -> Void

    static func == (a: KeyCapView, b: KeyCapView) -> Bool {
        a.key == b.key && a.width == b.width && a.layer == b.layer && a.shift == b.shift
            && a.returnKeyTitle == b.returnKeyTitle && a.isPressed == b.isPressed && a.cursorMode == b.cursorMode
    }

    var body: some View {
        face(pressed: isPressed, cursorMode: cursorMode)
            .frame(width: width, height: KeyboardKeysView.keyHeight)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { onKey(key.kind) }
    }

    private func face(pressed: Bool, cursorMode: Bool = false) -> some View {
        let shape = RoundedRectangle(cornerRadius: 8, style: .continuous)   // as round as Apple's keys
        // Moving the cursor: every key goes blank, like iOS's trackpad.
        return label(cursorMode: cursorMode)
            .opacity(cursorMode ? 0 : 1)
            .frame(width: width, height: KeyboardKeysView.keyHeight)
            .background(shape.fill(cursorMode ? palette.keyFace.opacity(0.55) : fill(pressed: pressed)))
            .background(shape.fill(palette.keyEdge).offset(y: 1))
            .overlay(alignment: .bottom) {
                if pressed, !cursorMode, case .character = key.kind { keyPreview }
            }
            .contentShape(Rectangle())
    }

    /// Enlarged letter above the finger while a key is held, like iOS.
    private var keyPreview: some View {
        let height = KeyboardKeysView.keyHeight
        return VStack(spacing: 0) {
            Text(displayCharacter)
                .font(.system(size: 34))
                .foregroundStyle(palette.keyText)
                .frame(width: width, height: height + 6)
            Spacer(minLength: 0)
        }
        .frame(width: width, height: height * 2 + 10)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(palette.keyFace)
                .shadow(color: .black.opacity(0.25), radius: 3, x: 0, y: 1)
        )
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var displayCharacter: String {
        guard case .character(let character) = key.kind else { return "" }
        return layer == .letters && shift != .off ? character.uppercased() : character
    }

    private var isAccentReturn: Bool {
        key.kind == .returnKey && returnKeyTitle != "return"
    }

    private func fill(pressed: Bool) -> Color {
        if isAccentReturn { return pressed ? palette.accent.opacity(0.85) : palette.accent }
        if key.kind == .shift && shift != .off { return palette.keyFace }
        if key.isFunction { return pressed ? (palette.keyFunctionPressed ?? palette.keyFace) : palette.keyFunction }
        return pressed ? palette.keyPressed : palette.keyFace
    }

    @ViewBuilder private func label(cursorMode: Bool) -> some View {
        switch key.kind {
        case .character(let character):
            Text(layer == .letters && shift != .off ? character.uppercased() : character)
                .font(.system(size: layer == .letters ? 23 : 21))
                .foregroundStyle(palette.keyText)
        case .shift:
            Image(systemName: shift == .locked ? "capslock.fill" : (shift == .once ? "shift.fill" : "shift"))
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(shift != .off ? palette.keyText : palette.functionText)
        case .delete:
            Image(systemName: "delete.left")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(palette.functionText)
        case .layer(let target):
            // Key glyphs, like the letters: not translated.
            Text(verbatim: target == .letters ? "ABC" : (target == .numbers ? "123" : "#+="))
                .font(.system(size: 16))
                .foregroundStyle(palette.functionText)
        case .emoji:
            Image(systemName: "face.smiling")
                .font(.system(size: 18))
                .foregroundStyle(palette.functionText)
        case .globe:
            Image(systemName: "globe")
                .font(.system(size: 17))
                .foregroundStyle(palette.functionText)
        case .space:
            if cursorMode {
                Label("Move cursor", systemImage: "arrow.left.and.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.spaceText)
            } else {
                Text("space", comment: "Caption on the space bar (like the iOS keyboard)")
                    .font(.system(size: 15))
                    .foregroundStyle(palette.spaceText)
            }
        case .returnKey:
            Text(KeyboardReturnKeyText.make(returnKeyTitle))
                .font(.system(size: 15, weight: isAccentReturn ? .semibold : .regular))
                .foregroundStyle(isAccentReturn ? palette.onAccent : palette.functionText)
        }
    }

    private var accessibilityLabel: String {
        switch key.kind {
        case .character(let c): return layer == .letters && shift != .off ? c.uppercased() : c
        case .shift:
            return shift == .locked
                ? String(localized: "Caps lock", comment: "VoiceOver label of the shift key while caps lock is on")
                : String(localized: "Shift", comment: "VoiceOver label of the shift key")
        case .delete: return String(localized: "Delete", comment: "VoiceOver label of the keyboard's delete (backspace) key")
        case .layer(let target):
            switch target {
            case .letters: return String(localized: "Letters", comment: "VoiceOver label of the key that switches back to the letter keys")
            case .numbers: return String(localized: "Numbers", comment: "VoiceOver label of the key that shows the number keys")
            case .symbols: return String(localized: "Symbols", comment: "VoiceOver label of the key that shows the symbol keys")
            }
        case .globe: return String(localized: "Next keyboard", comment: "VoiceOver label of the globe key that switches to the next keyboard")
        case .emoji: return String(localized: "Emoji", comment: "VoiceOver label of the key that opens the emoji panel")
        case .space: return String(localized: "Space", comment: "VoiceOver label of the space bar")
        case .returnKey: return KeyboardReturnKeyText.make(returnKeyTitle).localizedCapitalized
        }
    }
}

// MARK: - Emoji panel

/// Emoji in pages that scroll sideways (like Apple's), with the categories,
/// ABC and delete along the bottom.
struct KeyboardEmojiView: View {
    @Environment(\.keyboardPalette) private var palette
    let recent: [String]
    let onEmoji: (String) -> Void
    let onDelete: () -> Void
    let onClose: () -> Void

    @State private var selected: EmojiCategory?

    private struct Item: Identifiable {
        let id: String
        let emoji: String
    }

    private var categories: [EmojiCategory] {
        EmojiCategory.allCases.filter { $0 != .recent || !recent.isEmpty }
    }

    /// Every emoji in order; each category's first one is "<category>-0".
    private var items: [Item] {
        categories.flatMap { category in
            (category == .recent ? recent : category.emoji).enumerated().map {
                Item(id: "\(category.rawValue)-\($0.offset)", emoji: $0.element)
            }
        }
    }

    var body: some View {
        VStack(spacing: 4) {
            ScrollViewReader { proxy in
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHGrid(rows: Array(repeating: GridItem(.fixed(32), spacing: 1), count: 5), spacing: 2) {
                        ForEach(items) { item in
                            Button { onEmoji(item.emoji) } label: {
                                Text(item.emoji)
                                    .font(.system(size: 27))
                                    .frame(width: 40, height: 32)
                            }
                            .buttonStyle(KeyPressStyle())
                            .id(item.id)
                        }
                    }
                    .padding(.horizontal, 4)
                }
                .onChange(of: selected) { _, category in
                    guard let category else { return }
                    withAnimation(.easeOut(duration: 0.25)) { proxy.scrollTo("\(category.rawValue)-0", anchor: .leading) }
                }
            }
            .frame(maxHeight: .infinity)

            HStack(spacing: 0) {
                Button(action: onClose) {
                    Text(verbatim: "ABC")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(palette.functionText)
                        .frame(width: 48, height: 30)
                        .background(palette.keyFunction, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(String(localized: "Letters", comment: "VoiceOver label of the key that switches back to the letter keys"))

                ForEach(categories) { category in
                    Button { selected = category } label: {
                        Image(systemName: category.symbol)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(selected == category ? palette.accentIcon : palette.textSecondary)
                            .frame(maxWidth: .infinity, minHeight: 30)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(KeyPressStyle())
                    .accessibilityLabel(category.title)
                }

                Button(action: onDelete) {
                    Image(systemName: "delete.left")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(palette.functionText)
                        .frame(width: 48, height: 30)
                        .background(palette.keyFunction, in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(String(localized: "Delete", comment: "VoiceOver label of the keyboard's delete (backspace) key"))
            }
        }
    }
}

/// Light dim-on-press for strip chips and the side tab.
struct KeyPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

// MARK: - AI panel

struct KeyboardAIPanel: View {
    @Environment(\.keyboardPalette) private var palette
    let category: KeyboardCategory
    let categories: [KeyboardCategory]
    let replies: KeyboardRepliesState
    let fieldText: String
    let action: KeyboardActionState
    let engineName: String?
    let engines: KeyboardEnginesState
    let isEnginePickerOpen: Bool
    let showsBack: Bool
    let showsGlobe: Bool
    let onBack: () -> Void
    let onGlobe: () -> Void
    let onSelectCategory: (KeyboardCategory) -> Void
    let onApply: (RefineMode) -> Void
    let onUndo: () -> Void
    let onToggleEnginePicker: () -> Void
    let onSelectEngine: (AIEngine) -> Void
    let onSuggestReplies: () -> Void
    let onInsertReply: (String) -> Void
    let onResetReplies: () -> Void
    var simplified: KeyboardSimplifyState = .data(.empty)
    var repliesAvailable = true
    var onSimplify: () -> Void = {}
    var onCloseSimplify: () -> Void = {}
    var onTranslate: () -> Void = {}
    var onRetryResult: () -> Void = {}
    /// "In simple words" or "In Sinhala".
    var resultTitle = ""
    /// Set for a translation: its title becomes a language menu.
    var onTranslateLanguage: ((Language) -> Void)? = nil
    var onCompose: (WritingSituation) -> Void = { _ in }

    /// Simplify is showing something (working, a result or an error).
    private var isSimplifyOpen: Bool {
        if case .data(let result) = simplified { return result.text != nil }
        return true
    }

    /// The Gemini / ChatGPT / Key Brain AI list, when it's open.
    private var openEngines: KeyboardEngines? {
        guard isEnginePickerOpen, case .data(let engines) = engines, engines.canSwitch else { return nil }
        return engines
    }

    var body: some View {
        VStack(spacing: 6) {
            KeyboardPanelHeader(
                category: category,
                categories: categories,
                showsBack: showsBack,
                showsGlobe: showsGlobe,
                onBack: onBack,
                onGlobe: onGlobe,
                onSelectCategory: onSelectCategory,
                repliesAvailable: repliesAvailable
            )

            if category == .reply {
                Group {
                    if isSimplifyOpen {
                        KeyboardSimplifyView(state: simplified, title: resultTitle, onLanguage: onTranslateLanguage,
                                             repliesAvailable: repliesAvailable,
                                             onReply: onSuggestReplies, onRetry: onRetryResult, onClose: onCloseSimplify)
                    } else {
                        KeyboardReplyView(state: replies, fieldText: fieldText, action: action,
                                          repliesAvailable: repliesAvailable,
                                          onSuggest: onSuggestReplies, onSimplify: onSimplify, onTranslate: onTranslate,
                                          onInsert: onInsertReply,
                                          onReset: onResetReplies, onUndo: onUndo)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // The app's own text box is right above the keyboard, so the
                // panel doesn't repeat the text: a slim status bar, then the
                // tools across the full width.
                KeyboardPanelStatusBar(fieldText: fieldText, action: action, engineName: engineName,
                                       isTone: category == .tone, isWrite: category == .write, engines: engines, isEnginePickerOpen: isEnginePickerOpen,
                                       onUndo: onUndo, onToggleEnginePicker: onToggleEnginePicker)

                if let openEngines {
                    KeyboardEngineListView(engines: openEngines, onSelect: onSelectEngine)
                        .padding(8)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                        .background(palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
                        .transition(.opacity)
                } else {
                    if category == .write {
                        KeyboardSituationGrid(isRunning: action.runningMode == .compose, onPick: onCompose)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .transition(.opacity)
                    } else {
                        KeyboardToolGrid(modes: category.modes, running: action.runningMode, onApply: onApply)
                            .frame(maxHeight: .infinity, alignment: .top)
                            .transition(.opacity)
                    }
                }
            }
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .animation(.easeInOut(duration: 0.2), value: isEnginePickerOpen)
        // No background here: the keyboard's own (iOS's rounded keyboard
        // background with the Auto theme) shows through, like the typing view.
        .contentShape(Rectangle())
    }
}

struct KeyboardPanelHeader: View {
    @Environment(\.keyboardPalette) private var palette
    let category: KeyboardCategory
    var categories: [KeyboardCategory] = KeyboardCategory.available(replies: false)
    let showsBack: Bool
    let showsGlobe: Bool
    let onBack: () -> Void
    let onGlobe: () -> Void
    let onSelectCategory: (KeyboardCategory) -> Void
    var repliesAvailable = true

    var body: some View {
        HStack(spacing: 8) {
            if showsBack {
                Button(action: onBack) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left").font(.system(size: 11, weight: .bold))
                        Image(systemName: "keyboard").font(.system(size: 15, weight: .medium))
                    }
                    .foregroundStyle(palette.textPrimary)
                    .padding(.horizontal, 12)
                    .frame(height: 32)
                    .background(palette.card, in: Capsule())
                    .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                    .frame(height: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel("Back to keyboard")
            } else if categories.count > 3 || (categories.count > 2 && showsGlobe) {
                // Three tabs and a globe key: the logo alone, so nothing is pushed off the edge.
                BrandMark(size: 26)
            } else {
                BrandLockup(size: 24, color: palette.textPrimary)
            }

            Spacer(minLength: 4)

            KeyboardCategorySwitcher(categories: categories, selected: category, onSelect: onSelectCategory,
                                     repliesAvailable: repliesAvailable)

            if showsGlobe {
                Button(action: onGlobe) {
                    Image(systemName: "globe")
                        .font(.system(size: 17))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Next keyboard")
            }
        }
        .frame(height: 44)
    }
}

struct KeyboardCategorySwitcher: View {
    @Environment(\.keyboardPalette) private var palette
    var categories: [KeyboardCategory] = KeyboardCategory.available(replies: false)
    let selected: KeyboardCategory
    let onSelect: (KeyboardCategory) -> Void
    /// Without reply suggestions the copied-message tab is called Simplify.
    var repliesAvailable = true

    var body: some View {
        HStack(spacing: 2) {
            ForEach(categories) { category in
                Button { onSelect(category) } label: {
                    Text(category == .reply && !repliesAvailable
                         ? String(localized: "Message", comment: "Keyboard AI panel tab for a copied message (Simplify, Translate) when reply suggestions aren't available")
                         : category.title)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(selected == category ? palette.onAccent : palette.textSecondary)
                        .padding(.horizontal, categories.count > 3 ? 7 : (categories.count > 2 ? 10 : 12))
                        .frame(height: 28)
                        .background(selected == category ? palette.accent : .clear, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected == category ? .isSelected : [])
            }
        }
        .padding(2)
        .background(palette.card, in: Capsule())
        .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
    }
}

// MARK: - Write for a situation

/// The 12 situations, four across like the tones: tap one and the idea in
/// the field becomes that whole message.
struct KeyboardSituationGrid: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let isRunning: Bool
    let onPick: (WritingSituation) -> Void

    /// The tile that was tapped (shows progress while it writes).
    @State private var picked: WritingSituation?

    var body: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            ForEach(0..<3, id: \.self) { row in
                GridRow {
                    ForEach(Array(WritingSituation.allCases[(row * 4)..<(row * 4 + 4)])) { situation in
                        tile(situation)
                    }
                }
            }
        }
    }

    private func tile(_ situation: WritingSituation) -> some View {
        let running = isRunning && picked == situation
        return Button {
            picked = situation
            onPick(situation)
        } label: {
            VStack(spacing: 3) {
                Group {
                    if running {
                        ProgressView().controlSize(.small).tint(palette.accentIcon)
                    } else if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(palette.accentIcon)
                    } else {
                        SituationIcon(situation: situation, size: 18)
                    }
                }
                .frame(width: 24, height: 24)
                .background(situation.iconTint(dark: palette.isDark).opacity(0.15),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(situation.shortTitle)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(running ? palette.accentIcon : palette.cardStroke, lineWidth: running ? 2 : 1))
        }
        .buttonStyle(KeyPressStyle())
        .disabled(isRunning)
        .accessibilityLabel(situation.title)
        .accessibilityHint(String(localized: "Writes the whole message from what you typed"))
    }
}

// MARK: - Tool grid

struct KeyboardToolGrid: View {
    let modes: [RefineMode]
    let running: RefineMode?
    let onApply: (RefineMode) -> Void

    /// Four across: the 8 tones fill two rows. With the 7 rewrite tools, "To
    /// English" takes two places so both rows are full.
    private static let columns = 4

    private func span(_ mode: RefineMode) -> Int {
        mode == .transliterate && modes.count % Self.columns == Self.columns - 1 ? 2 : 1
    }

    private var rows: [[RefineMode]] {
        var rows: [[RefineMode]] = [[]]
        var used = 0
        for mode in modes {
            if used + span(mode) > Self.columns {
                rows.append([])
                used = 0
            }
            rows[rows.count - 1].append(mode)
            used += span(mode)
        }
        return rows
    }

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            Grid(horizontalSpacing: 6, verticalSpacing: 6) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    GridRow {
                        ForEach(row) { mode in
                            KeyboardToolButton(mode: mode, isRunning: running == mode, isWide: span(mode) == 2,
                                               isCompact: rows.count > 2) {
                                onApply(mode)
                            }
                            .gridCellColumns(span(mode))
                        }
                    }
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
    }
}

/// Tapping a tool rewrites the field straight away. Other tools stay fully
/// visible while one runs; tapping another simply switches to it. "To
/// English", the main tool, stands out in the accent color.
struct KeyboardToolButton: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let mode: RefineMode
    let isRunning: Bool
    /// Two grid places wide: icon beside the name, with a one-line description.
    var isWide = false
    /// Three rows (the 11 tones): smaller tiles, so every row fits the panel.
    var isCompact = false
    let action: () -> Void

    private var isFeatured: Bool { mode == .transliterate }

    private var badge: some View {
        icon
            .frame(width: isCompact ? 24 : 30, height: isCompact ? 24 : 30)
            .background(isFeatured ? Color.white.opacity(0.2) : mode.iconTint(dark: palette.isDark).opacity(0.15),
                        in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    var body: some View {
        Button(action: action) {
            Group {
                if isWide {
                    HStack(spacing: 10) {
                        badge
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mode.title)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(isFeatured ? palette.onAccent : palette.textPrimary)
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text(mode.subtitle)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(isFeatured ? palette.onAccent.opacity(0.85) : palette.textSecondary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.85)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 10)
                } else {
                    VStack(spacing: isCompact ? 3 : 5) {
                        badge
                        Text(mode.title)
                            .font(.system(size: isCompact ? 11 : 11.5, weight: .semibold))
                            .foregroundStyle(isFeatured ? palette.onAccent : palette.textPrimary)
                            .multilineTextAlignment(.center)
                            .lineLimit(isCompact ? 1 : 2)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 4)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: isCompact ? 48 : 72)
            .background(isFeatured ? palette.accent : palette.card,
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(isRunning ? palette.accentIcon : (isFeatured ? .clear : palette.cardStroke),
                            lineWidth: isRunning ? 2 : 1)
            )
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(mode.title)
        .accessibilityHint("Rewrites the text in the field")
    }

    @ViewBuilder private var icon: some View {
        if isRunning {
            ProgressView().controlSize(.small).tint(isFeatured ? palette.onAccent : palette.accentIcon)
        } else if isLocked {
            Image(systemName: "lock.fill")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(isFeatured ? palette.onAccent : palette.accentIcon)
        } else {
            ToolIcon(mode: mode, size: isCompact ? 18 : 22, color: isFeatured ? palette.onAccent : nil)
        }
    }
}

// MARK: - Status bar (what the AI is doing + which AI)

/// One line above the tools: a hint, progress, "Improve applied · Undo" or
/// an error, and on the right the Key Brain AI / Gemini / ChatGPT switch.
struct KeyboardPanelStatusBar: View {
    @Environment(\.keyboardPalette) private var palette
    let fieldText: String
    let action: KeyboardActionState
    let engineName: String?
    /// The Tone tab is open: hints say "tone", not "tool".
    var isTone = false
    /// The Write tab: hints ask for a short idea.
    var isWrite = false
    let engines: KeyboardEnginesState
    let isEnginePickerOpen: Bool
    let onUndo: () -> Void
    let onToggleEnginePicker: () -> Void

    private var isIdle: Bool {
        if case .data(.idle) = action { return true }
        return false
    }

    var body: some View {
        HStack(spacing: 8) {
            Group {
                if isEnginePickerOpen {
                    Text("AI tools use")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                } else if isIdle && fieldText.isEmpty {
                    Label {
                        if isWrite {
                            Text("Type a few words, then pick what you're writing.",
                                 comment: "Placeholder in the keyboard's Write tab when the text field is empty")
                        } else if isTone {
                            Text("Type something, then tap a tone to rewrite it.",
                                 comment: "Placeholder in the keyboard's AI panel (Tone tab) when the text field is empty")
                        } else {
                            Text("Type something, then tap a tool to rewrite it.",
                                 comment: "Placeholder in the keyboard's AI panel when the text field is empty")
                        }
                    } icon: {
                        Image(systemName: "hand.tap")
                    }
                    .font(.system(size: 12))
                    .foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                } else if isIdle && isWrite {
                    // The idea the message will be written from.
                    HStack(spacing: 6) {
                        Image(systemName: "text.quote")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(palette.accentIcon)
                        Text("Your idea: \u{201C}\(fieldText.trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: "\n", with: " "))\u{201D}",
                             comment: "Keyboard Write tab: the text the message will be written from. Use your language's quotation marks")
                            .font(.system(size: 12))
                            .foregroundStyle(palette.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.head)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    KeyboardStatusView(action: action, engineName: engineName, isTone: isTone, isWrite: isWrite, onUndo: onUndo)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            KeyboardEngineSwitcherView(state: engines, isOpen: isEnginePickerOpen, onToggle: onToggleEnginePicker)
        }
        .padding(.leading, 12)
        .padding(.trailing, 6)
        .frame(height: 40)
        .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
        .animation(.easeInOut(duration: 0.2), value: isIdle)
    }
}

// MARK: - Reply (loading / data / failure)

/// The Reply tab: suggests replies to a copied message. Whatever is typed in
/// the field is the user's idea; the replies follow it and replace it.
struct KeyboardReplyView: View {
    let state: KeyboardRepliesState
    let fieldText: String
    let action: KeyboardActionState
    var repliesAvailable = true
    let onSuggest: () -> Void
    var onSimplify: () -> Void = {}
    var onTranslate: () -> Void = {}
    let onInsert: (String) -> Void
    let onReset: () -> Void
    let onUndo: () -> Void

    var body: some View {
        switch state {
        case .loading(let message):
            KeyboardReplyLoadingView(message: message)
        case .data(let replies):
            if replies.suggestions.isEmpty {
                KeyboardReplyStartView(fieldText: fieldText, action: action, repliesAvailable: repliesAvailable,
                                       onSuggest: onSuggest, onSimplify: onSimplify, onTranslate: onTranslate, onUndo: onUndo)
            } else {
                KeyboardReplyListView(replies: replies, action: action, onInsert: onInsert,
                                      onAgain: onSuggest, onReset: onReset, onUndo: onUndo)
            }
        case .failure(let error):
            KeyboardReplyFailureView(error: error, onRetry: onSuggest)
        }
    }
}

/// Card used by every Reply state.
private struct KeyboardReplyCard<Content: View>: View {
    @Environment(\.keyboardPalette) private var palette
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
    }
}

private struct KeyboardReplyStartView: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    let fieldText: String
    let action: KeyboardActionState
    let repliesAvailable: Bool
    let onSuggest: () -> Void
    let onSimplify: () -> Void
    let onTranslate: () -> Void
    let onUndo: () -> Void

    private var idea: String { fieldText.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 8) {
            KeyboardReplyCard {
                VStack(alignment: .leading, spacing: 6) {
                    Text(repliesAvailable ? String(localized: "Reply to a message")
                                          : String(localized: "Understand a message",
                                                   comment: "Title of the keyboard's Simplify tab: get a copied message in plain words"))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.textPrimary)
                    KeyboardReplyStep(number: 1, text: String(localized: "Copy the message in the chat",
                                                              comment: "Reply tab, step 1: copy the message you want to reply to"))
                    if !repliesAvailable {
                        KeyboardReplyStep(number: 2, text: String(localized: "Tap Simplify or Translate to read it your way",
                                                                  comment: "Copied-message tab, step 2. 'Simplify' and 'Translate' are the buttons under these steps"))
                    } else {
                    KeyboardReplyStep(number: 2, text: idea.isEmpty
                        ? String(localized: "Optional: type your idea, in any language",
                                 comment: "Reply tab, step 2: optionally type what you want to say")
                        : String(localized: "Your idea: \u{201C}\(idea)\u{201D}",
                                 comment: "Reply tab, step 2 once something is typed; the value is the user's typed text. Use your language's quotation marks"))
                    KeyboardReplyStep(number: 3, text: String(localized: "Simplify or Translate it to read it, or Suggest replies",
                                                              comment: "Reply tab, step 3. 'Simplify', 'Translate' and 'Suggest replies' are the buttons under these steps: use the same words as those buttons"))
                    }
                    Spacer(minLength: 0)
                    if case .data(.applied) = action {
                        KeyboardStatusView(action: action, onUndo: onUndo)
                    }
                }
            }

            HStack(spacing: 8) {
                KeyboardMessageActionButton(mode: .simplify, isFilled: true, isLocked: isLocked, action: onSimplify)
                KeyboardMessageActionButton(mode: .translate, isFilled: true, isLocked: isLocked, action: onTranslate)
            }
            if repliesAvailable {
                KeyboardSuggestRepliesButton(isLocked: isLocked, action: onSuggest)
            }
        }
    }
}

/// "Simplify" or "Translate" in the copied-message tab: half the row each,
/// plain like a key (or filled when there are no reply suggestions).
private struct KeyboardMessageActionButton: View {
    @Environment(\.keyboardPalette) private var palette
    let mode: RefineMode
    let isFilled: Bool
    let isLocked: Bool
    let action: () -> Void

    private var tool: QuickTool { mode == .translate ? .translateMessage : .simplifyMessage }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Group {
                    if isLocked {
                        Image(systemName: "lock.fill").font(.system(size: 13, weight: .semibold))
                    } else {
                        QuickToolIcon(tool: tool, size: 20, color: isFilled ? .white : nil)
                    }
                }
                .frame(width: 24, height: 24)
                Text(mode.title)
                    .font(.system(size: 15, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isFilled ? .white : palette.textPrimary)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isFilled ? AnyShapeStyle(KeyboardReplyFill.gradient(dark: palette.isDark)) : AnyShapeStyle(palette.card),
                        in: Capsule())
            .overlay(Capsule().stroke(isFilled ? Color.white.opacity(0.12) : palette.cardStroke, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(KeyboardQuickToolLabel.make(tool))
    }
}

/// The color of the Reply buttons ("Suggest replies", "Reply to copied
/// message"): the deep ink-to-indigo of the app's Signature card on light
/// keyboards, the brand violet-to-purple on dark ones (where ink would
/// disappear). White text reads on both.
enum KeyboardReplyFill {
    static func gradient(dark: Bool) -> LinearGradient {
        dark
            ? LinearGradient(colors: [Color(hex: 0x6D4AFF), Color(hex: 0x8E46F5)],
                             startPoint: .leading, endPoint: .trailing)
            : LinearGradient(colors: [Color(hex: 0x17122B), Color(hex: 0x3A2A8C)],
                             startPoint: .leading, endPoint: .trailing)
    }
}

/// The Reply tab's main button: one slim, full-width bar with the Reply icon,
/// like the keyboard's own return key rather than a big block.
private struct KeyboardSuggestRepliesButton: View {
    @Environment(\.keyboardPalette) private var palette
    let isLocked: Bool
    let action: () -> Void

    private var fill: LinearGradient { KeyboardReplyFill.gradient(dark: palette.isDark) }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Group {
                    if isLocked {
                        Image(systemName: "lock.fill").font(.system(size: 13, weight: .semibold))
                    } else {
                        QuickToolIcon(tool: .reply, size: 20, color: .white)
                    }
                }
                .frame(width: 24, height: 24)
                Text("Suggest replies", comment: "Main button in the keyboard's Reply tab")
                    .font(.system(size: 15, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .opacity(0.85)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 16)
            .frame(maxWidth: .infinity, minHeight: 46)
            .background(fill, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.12), lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel("Suggest replies to the copied message")
    }
}

private struct KeyboardReplyStep: View {
    @Environment(\.keyboardPalette) private var palette
    let number: Int
    let text: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text("\(number)")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(palette.onAccent)
                .frame(width: 16, height: 16)
                .background(palette.accentIcon, in: Circle())
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(palette.textSecondary)
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct KeyboardReplyLoadingView: View {
    @Environment(\.keyboardPalette) private var palette
    let message: String

    var body: some View {
        KeyboardReplyCard {
            VStack(alignment: .leading, spacing: 10) {
                KeyboardReplyQuote(message: message)
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(palette.accentIcon)
                    Text("Writing replies…")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                }
                Spacer(minLength: 0)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// "To: <copied message>", one line.
private struct KeyboardReplyQuote: View {
    @Environment(\.keyboardPalette) private var palette
    let message: String

    var body: some View {
        HStack(spacing: 6) {
            Rectangle().fill(palette.accentIcon).frame(width: 3, height: 16)
            Text(message.replacingOccurrences(of: "\n", with: " "))
                .font(.system(size: 12))
                .foregroundStyle(palette.textSecondary)
                .lineLimit(1)
        }
        .accessibilityLabel("Replying to: \(message)")
    }
}

private struct KeyboardReplyListView: View {
    @Environment(\.keyboardPalette) private var palette
    let replies: KeyboardReplies
    let action: KeyboardActionState
    let onInsert: (String) -> Void
    let onAgain: () -> Void
    let onReset: () -> Void
    let onUndo: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 6) {
                KeyboardReplyQuote(message: replies.message ?? "")
                Spacer(minLength: 4)
                Button(action: onAgain) {
                    Label {
                        Text("New", comment: "Button in the Reply tab: suggest a new set of replies")
                    } icon: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(palette.accentIcon)
                    .frame(minWidth: 44, minHeight: 28)
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel("Suggest new replies")
                Button(action: onReset) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(palette.textSecondary)
                        .frame(width: 32, height: 28)
                }
                .accessibilityLabel("Close replies")
            }

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 6) {
                    ForEach(replies.suggestions, id: \.self) { reply in
                        Button { onInsert(reply) } label: {
                            HStack(alignment: .top, spacing: 8) {
                                Text(reply)
                                    .font(.system(size: 13))
                                    .foregroundStyle(palette.textPrimary)
                                    .multilineTextAlignment(.leading)
                                    .fixedSize(horizontal: false, vertical: true)
                                Spacer(minLength: 4)
                                Image(systemName: "arrow.up.circle.fill")
                                    .font(.system(size: 18))
                                    .foregroundStyle(palette.accentIcon)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                            .background(palette.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(KeyPressStyle())
                        .accessibilityLabel(reply)
                        .accessibilityHint("Puts this reply in the message field")
                    }
                }
            }

            if case .data(.applied) = action {
                KeyboardStatusView(action: action, onUndo: onUndo)
                    .padding(.horizontal, 4)
            }
        }
    }
}

// MARK: - Simplify (loading / data / failure)

/// The copied message in plain, simple words: to read, never put in the field.
struct KeyboardSimplifyView: View {
    let state: KeyboardSimplifyState
    /// "In simple words" or "In Sinhala".
    var title = ""
    /// A translation: the title is a menu to pick another language.
    var onLanguage: ((Language) -> Void)? = nil
    let repliesAvailable: Bool
    let onReply: () -> Void
    let onRetry: () -> Void
    let onClose: () -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardSimplifyLoadingView(title: title, onLanguage: onLanguage, onClose: onClose)
        case .data(let result):
            KeyboardSimplifyResultView(title: title, onLanguage: onLanguage, text: result.text ?? "",
                                       repliesAvailable: repliesAvailable, onReply: onReply, onClose: onClose)
        case .failure(let error):
            VStack(spacing: 6) {
                KeyboardSimplifyHeader(title: title, onLanguage: onLanguage, onClose: onClose)
                KeyboardReplyFailureView(error: error, onRetry: onRetry)
            }
        }
    }
}

/// "In simple words" with the Simplify icon, and ✕ to go back.
private struct KeyboardSimplifyHeader: View {
    @Environment(\.keyboardPalette) private var palette
    let title: String
    var onLanguage: ((Language) -> Void)? = nil
    let onClose: () -> Void

    var body: some View {
        HStack(spacing: 6) {
            QuickToolIcon(tool: title == String(localized: "In simple words", comment: "Header above a copied message rewritten in plain words (keyboard Simplify)")
                          ? .simplifyMessage : .translateMessage, size: 16)
            if let onLanguage {
                // "In Japanese ⌄": pick another language; it's translated again.
                Menu {
                    ForEach(Language.translateChoices) { language in
                        Button { onLanguage(language) } label: {
                            Text(verbatim: "\(language.flag)  \(language.displayName)")
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(palette.textPrimary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(palette.accentIcon)
                    }
                    .frame(minHeight: 30)
                    .contentShape(Rectangle())
                }
                .accessibilityHint(String(localized: "Choose the language to translate into",
                                          comment: "VoiceOver hint on the translated message's title"))
            } else {
                Text(title)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
            }
            Spacer(minLength: 4)
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(palette.textSecondary)
                    .frame(width: 26, height: 26)
                    .background(palette.card, in: Circle())
                    .frame(width: 40, height: 30)
                    .contentShape(Rectangle())
            }
            .buttonStyle(KeyPressStyle())
            .accessibilityLabel(String(localized: "Dismiss"))
        }
        .padding(.leading, 4)
    }
}

private struct KeyboardSimplifyLoadingView: View {
    @Environment(\.keyboardPalette) private var palette
    var title = ""
    var onLanguage: ((Language) -> Void)? = nil
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            KeyboardSimplifyHeader(title: title, onLanguage: onLanguage, onClose: onClose)
            KeyboardReplyCard {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small).tint(palette.accentIcon)
                    Text("Working on it…", comment: "Keyboard: shown while a copied message is being simplified or translated")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(palette.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
        }
    }
}

private struct KeyboardSimplifyResultView: View {
    @Environment(\.keyboardPalette) private var palette
    @Environment(\.keyboardAILocked) private var isLocked
    var title = ""
    var onLanguage: ((Language) -> Void)? = nil
    let text: String
    let repliesAvailable: Bool
    let onReply: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 6) {
            KeyboardSimplifyHeader(title: title, onLanguage: onLanguage, onClose: onClose)
            // Long messages scroll; nothing is cut.
            ScrollView(.vertical, showsIndicators: true) {
                Text(text)
                    .font(.system(size: 15))
                    .lineSpacing(3)
                    .foregroundStyle(palette.textPrimary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
            if repliesAvailable {
                KeyboardSuggestRepliesButton(isLocked: isLocked, action: onReply)
            }
        }
    }
}

private struct KeyboardReplyFailureView: View {
    @Environment(\.keyboardPalette) private var palette
    let error: Error
    let onRetry: () -> Void

    var body: some View {
        KeyboardReplyCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(palette.danger)
                    Text(KeyboardErrorText.make(error))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(palette.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Button(action: onRetry) {
                    Text("Try again")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(palette.onAccent)
                        .padding(.horizontal, 16)
                        .frame(height: 32)
                        .background(palette.accent, in: Capsule())
                        .frame(minHeight: 44)
                }
                .buttonStyle(KeyPressStyle())
                Spacer(minLength: 0)
            }
        }
    }
}

// MARK: - AI engine switcher (loading / data / failure)

/// The small "Gemini ▾" pill in the field card. Hidden until the user has
/// saved at least one key of their own (then there is something to switch to).
struct KeyboardEngineSwitcherView: View {
    let state: KeyboardEnginesState
    let isOpen: Bool
    let onToggle: () -> Void

    var body: some View {
        switch state {
        case .loading:
            KeyboardEngineSwitcherLoadingView()
        case .data(let engines):
            KeyboardEngineSwitcherDataView(engines: engines, isOpen: isOpen, onToggle: onToggle)
        case .failure(let error):
            KeyboardEngineSwitcherFailureView(error: error)
        }
    }
}

private struct KeyboardEngineSwitcherLoadingView: View {
    @Environment(\.keyboardPalette) private var palette

    var body: some View {
        ProgressView().controlSize(.mini).tint(palette.accentIcon)
    }
}

private struct KeyboardEngineSwitcherDataView: View {
    @Environment(\.keyboardPalette) private var palette
    let engines: KeyboardEngines
    let isOpen: Bool
    let onToggle: () -> Void

    var body: some View {
        if engines.canSwitch, let selected = engines.selected {
            Button(action: onToggle) {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles").font(.system(size: 9, weight: .bold))
                    Text(selected.title)
                        .font(.system(size: 11, weight: .bold))
                        .lineLimit(1)
                    Image(systemName: isOpen ? "xmark" : "chevron.down").font(.system(size: 8, weight: .heavy))
                }
                .fixedSize()
                .foregroundStyle(palette.accentIcon)
                .padding(.horizontal, 9)
                .frame(height: 24)
                .background(palette.panelBackground, in: Capsule())
                .overlay(Capsule().stroke(palette.cardStroke, lineWidth: 1))
                .frame(minHeight: 32)
                .contentShape(Rectangle())
            }
            .buttonStyle(KeyPressStyle())
            .layoutPriority(1)
            .accessibilityLabel(isOpen
                ? String(localized: "Close AI choice", comment: "VoiceOver label of the AI switcher pill while its list is open")
                : String(localized: "AI tools use \(selected.title). Change",
                         comment: "VoiceOver label of the AI switcher pill; the value is an AI name such as 'Key Brain AI' or 'Gemini'"))
        }
    }
}

private struct KeyboardEngineSwitcherFailureView: View {
    @Environment(\.keyboardPalette) private var palette
    let error: Error

    var body: some View {
        Image(systemName: "exclamationmark.triangle.fill")
            .font(.system(size: 11))
            .foregroundStyle(palette.danger)
            .accessibilityLabel(error.localizedDescription)
    }
}

/// The open list: Key Brain AI and each saved key, with its model.
struct KeyboardEngineListView: View {
    @Environment(\.keyboardPalette) private var palette
    let engines: KeyboardEngines
    let onSelect: (AIEngine) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 4) {
                ForEach(engines.options) { option in
                    Button { onSelect(option.engine) } label: {
                        HStack(spacing: 8) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(option.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(palette.textPrimary)
                                Text(option.detail)
                                    .font(.system(size: 10, design: option.engine == .keyBrain ? .default : .monospaced))
                                    .foregroundStyle(palette.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: option.isSelected ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 17))
                                .foregroundStyle(option.isSelected ? palette.accentIcon : palette.cardStroke)
                        }
                        .padding(.horizontal, 10)
                        .frame(minHeight: 40)
                        .background(option.isSelected ? palette.panelBackground : .clear,
                                    in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(KeyPressStyle())
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(option.isSelected ? [.isSelected] : [])
                }
            }
        }
    }
}

// MARK: - Status (loading / data / failure)

struct KeyboardStatusView: View {
    let action: KeyboardActionState
    var engineName: String? = nil
    var isTone = false
    var isWrite = false
    let onUndo: () -> Void

    var body: some View {
        switch action {
        case .loading(let mode):
            KeyboardStatusLoadingView(mode: mode, engineName: engineName)
        case .data(let data):
            KeyboardStatusDataView(data: data, isTone: isTone, isWrite: isWrite, onUndo: onUndo)
        case .failure(let error):
            KeyboardStatusFailureView(error: error)
        }
    }
}

private struct KeyboardStatusLoadingView: View {
    @Environment(\.keyboardPalette) private var palette
    let mode: RefineMode
    let engineName: String?

    var body: some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small).tint(palette.accentIcon)
            Text(KeyboardProgressText.make(mode: mode, engineName: engineName))
                .font(.system(size: 12)).foregroundStyle(palette.textSecondary)
                .lineLimit(1).minimumScaleFactor(0.85)
            Spacer()
        }
        .frame(minHeight: 30)
    }
}

private struct KeyboardStatusDataView: View {
    @Environment(\.keyboardPalette) private var palette
    let data: KeyboardActionData
    var isTone = false
    var isWrite = false
    let onUndo: () -> Void

    var body: some View {
        switch data {
        case .idle:
            HStack(spacing: 6) {
                Image(systemName: "hand.tap").font(.system(size: 11, weight: .semibold)).foregroundStyle(palette.accentIcon)
                Text(isWrite ? String(localized: "Pick what you're writing", comment: "Keyboard AI panel hint on the Write tab")
                     : isTone ? String(localized: "Tap a tone to rewrite", comment: "Keyboard AI panel hint on the Tone tab")
                     : String(localized: "Tap a tool to rewrite"))
                    .font(.system(size: 12)).foregroundStyle(palette.textSecondary)
                Spacer()
            }
            .frame(minHeight: 30)
        case .applied(let applied):
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: 12)).foregroundStyle(palette.success)
                Text("\(applied.title) applied", comment: "Keyboard status after a tool changed the text, e.g. 'Improve applied' or 'Reply applied'")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(palette.textSecondary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                Button(action: onUndo) {
                    Text("Undo", comment: "Button: puts back the text as it was before the AI tool changed it")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(palette.onAccent)
                        .padding(.horizontal, 12)
                        .frame(height: 28)
                        .background(palette.accent, in: Capsule())
                }
                .buttonStyle(KeyPressStyle())
            }
            .frame(minHeight: 30)
        }
    }
}

private struct KeyboardStatusFailureView: View {
    @Environment(\.keyboardPalette) private var palette
    let error: Error

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "exclamationmark.triangle.fill").font(.system(size: 12)).foregroundStyle(palette.danger)
            Text(KeyboardErrorText.make(error))
                .font(.system(size: 11)).foregroundStyle(palette.textSecondary).lineLimit(2)
            Spacer(minLength: 0)
        }
        .frame(minHeight: 30)
    }
}

extension KeyboardActionState {
    var runningMode: RefineMode? {
        if case .loading(let mode) = self { return mode }
        return nil
    }
}
