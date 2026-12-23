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
    /// QWERTY or the Sinhala keys.
    var letters: KeyboardLetters = .english
    /// The current language's label for the language key (nil: English only).
    var languageKey: String? = nil
    /// The space bar's caption when there's more than one language ("සිංහල").
    var spaceTitle: String? = nil
    /// Phonetic typing: the letter each key gives, in its corner (k ක).
    var keyHints: [String: String] = [:]
    /// Letters that show accents when held (French).
    var accents: [String: [String]] = [:]
    /// Near-miss taps use this language's letter odds (nil: the profile's).
    var letterLanguage: TypingLanguage? = nil
    let returnKeyTitle: String
    let action: KeyboardActionState
    let suggestions: [String]
    /// Autocorrect's plan for the word being typed (shown instead of suggestions).
    var correction: KeyboardCorrection? = nil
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
    /// Swipe typing is on (Settings) and the keyboard types English.
    var swipes = false
    var onSwipe: ([String]) -> Void = { _ in }
    var edit = KeyboardEditActions()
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
    /// A writing tool on the quick strip.
    var onCompose: (WritingSituation) -> Void = { _ in }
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
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                KeyboardQuickStrip(
                    action: action,
                    suggestions: suggestions,
                    correction: correction,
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
                    onTranslateCopy: onTranslateCopy, onCompose: onCompose,
                    repliesAvailable: repliesAvailable,
                    possibleMistakes: possibleMistakes,
                    onFixMistakes: onFixMistakes,
                    onDismissMistakes: onDismissMistakes,
                    edit: edit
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
                    .padding(.vertical, 6)
            } else {
                KeyboardKeysView(
                    rows: KeyboardLayout.rows(for: layer, showsGlobe: showsGlobeKey, letters: letters,
                                              shifted: shift != .off, languageKey: languageKey),
                    layer: layer,
                    shift: shift,
                    returnKeyTitle: returnKeyTitle,
                    spaceTitle: spaceTitle,
                    keyHints: keyHints,
                    accents: accents,
                    letterLanguage: letterLanguage,
                    onKey: onKey,
                    onMoveCursor: onMoveCursor,
                    onDeleteWord: onDeleteWord,
                    context: typingContext,
                    swipes: swipes && letters == .english,
                    onSwipe: onSwipe,
                    // The margins are part of the keys' touch area (see KeyboardKeysView).
                    insets: EdgeInsets(top: 6, leading: 4, bottom: 6, trailing: 4)
                )
            }
        }
        .padding(.top, 4)
    }
}

// MARK: - Quick strip (loading / data / failure)

/// One-tap tools that rewrite the field in place. While a tool runs the strip
/// shows progress; afterwards it offers Undo. No scrolling, so nothing is
/// clipped or blurred at the edges.
struct KeyboardQuickStrip: View {
    let action: KeyboardActionState
    let suggestions: [String]
    /// Autocorrect's plan for the word being typed (shown instead of suggestions).
    var correction: KeyboardCorrection? = nil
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
    /// A writing tool on the quick strip.
    var onCompose: (WritingSituation) -> Void = { _ in }
    /// Reply suggestions can be made; without them the offer is just Simplify.
    var repliesAvailable = true
    /// Spelling mistakes in the sentence just finished (strip offers Fix).
    var possibleMistakes: Int? = nil
    var onFixMistakes: () -> Void = {}
    var onDismissMistakes: () -> Void = {}
    /// Cut, copy and paste.
    var edit = KeyboardEditActions()

    var body: some View {
        Group {
            switch action {
            case .loading(let mode):
                KeyboardStripLoadingView(mode: mode, engineName: engineName, onCancel: onCancel)
            case .data(.idle) where edit.hasSelection:
                KeyboardStripEditView(edit: edit)
            case .data(.idle) where !isTypingWord && edit.pasteOffer != nil:
                KeyboardStripPasteOfferView(offer: edit.pasteOffer ?? .cut, onPaste: edit.onPaste,
                                            onDismiss: onDismissReplyToCopy)
            case .data(.idle):
                // Mid-word the suggestions layout stays put even with nothing to
                // suggest (common for romanized words), so the strip doesn't
                // flicker between it and the tools on every letter.
                // Between words, a copied message or a finished sentence with
                // mistakes comes before next-word predictions.
                if !isTypingWord && offersReplyToCopy {
                    KeyboardStripReplyOfferView(repliesAvailable: repliesAvailable, onReply: onReplyToCopy,
                                                onSimplify: onSimplifyCopy, onTranslate: onTranslateCopy,
                                                onPaste: edit.onPaste,
                                                onDismiss: onDismissReplyToCopy)
                } else if !isTypingWord, let possibleMistakes {
                    KeyboardStripMistakesView(count: possibleMistakes, onFix: onFixMistakes, onDismiss: onDismissMistakes)
                } else if suggestions.isEmpty && !isTypingWord {
                    KeyboardStripChipsView(onApply: onApply, onReplyTool: onReplyToCopy, onSimplifyTool: onSimplifyCopy,
                                           onTranslateTool: onTranslateCopy, onWriteTool: onCompose)
                } else {
                    // Mid-word: suggestions and the tools share the strip, so the
                    // tools never need a space to come back.
                    HStack(spacing: 6) {
                        KeyboardStripSuggestionsView(suggestions: suggestions, correction: correction,
                                                     onSelect: onSuggestion)
                        Rectangle()
                            .fill(Color.secondary.opacity(0.25))
                            .frame(width: 1, height: 26)
                        KeyboardStripToolIcons(onApply: onApply,
                                               onReply: offersReplyToCopy && repliesAvailable ? onReplyToCopy : nil,
                                               onReplyTool: onReplyToCopy, onSimplifyTool: onSimplifyCopy,
                                               onTranslateTool: onTranslateCopy, onWriteTool: onCompose)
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

/// Suggestion slots: the best match (bold) and one more. With a correction
/// waiting, like iOS: the word as typed in quotes (tap to keep it), then the
/// correction in the accent colour (what space will put in).
private struct KeyboardStripSuggestionsView: View {
    @Environment(\.keyboardPalette) private var palette
    let suggestions: [String]
    var correction: KeyboardCorrection? = nil
    let onSelect: (String) -> Void

    var body: some View {
        if let correction {
            HStack(spacing: 0) {
                Button { onSelect(correction.typed) } label: {
                    Text(verbatim: "\u{201C}\(correction.typed)\u{201D}")
                        .font(.system(size: 16))
                        .foregroundStyle(palette.keyText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(String(localized: "Keep \(correction.typed)",
                                           comment: "VoiceOver: keep the word as typed instead of the autocorrection"))
                Rectangle()
                    .fill(palette.keyEdge.opacity(0.6))
                    .frame(width: 1, height: 24)
                Button { onSelect(correction.corrected) } label: {
                    Text(verbatim: correction.corrected)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(palette.accent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(KeyPressStyle())
                .accessibilityLabel(String(localized: "Correct to \(correction.corrected)",
                                           comment: "VoiceOver: the autocorrection space will put in"))
            }
            .frame(maxWidth: .infinity)
        } else {
            plainSuggestions
        }
    }

    private var plainSuggestions: some View {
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
    /// A writing tool as one of the quick tools.
    var onWriteTool: (WritingSituation) -> Void = { _ in }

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
        case .write(let situation): onWriteTool(situation)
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
    /// A writing tool as one of the quick tools.
    var onWriteTool: (WritingSituation) -> Void = { _ in }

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
        case .write(let situation): onWriteTool(situation)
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
        case .mode, .write: return tool.title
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
    var onPaste: () -> Void = {}
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 5) {
            if repliesAvailable {
                KeyboardCopyOfferButton(tool: .reply, title: String(localized: "Reply", comment: "Keyboard panel tab: reply suggestions"),
                                        isFilled: true, isCompact: true,
                                        hint: String(localized: "Suggests replies to the message you copied"),
                                        action: onReply)
            }
            // One violet button, the main action (Reply, or Simplify without
            // replies); the others look like keys with their colored icons.
            KeyboardCopyOfferButton(tool: .simplifyMessage, title: RefineMode.simplify.title,
                                    isFilled: !repliesAvailable, isCompact: true,
                                    hint: String(localized: "Shows the message you copied in plain, simple words"),
                                    action: onSimplify)
            KeyboardCopyOfferButton(tool: .translateMessage, title: RefineMode.translate.title,
                                    isFilled: false, isCompact: true,
                                    hint: String(localized: "Shows the message you copied in your language"),
                                    action: onTranslate)
            KeyboardStripIconButton(systemImage: "doc.on.clipboard",
                                    label: String(localized: "Paste", comment: "Keyboard button: paste what was copied"),
                                    action: onPaste)
            KeyboardStripCloseButton(label: String(localized: "Not now"), action: onDismiss)
        }
    }
}

// MARK: - Cut, copy and paste

/// What the strip needs for cut, copy and paste.
struct KeyboardEditActions {
    var hasSelection = false
    var canPaste = false
    var justCopied = false
    var pasteOffer: KeyboardPasteOffer?
    var onCut: () -> Void = {}
    var onCopy: () -> Void = {}
    var onPaste: () -> Void = {}
}

/// Text selected in the field: Cut, Copy and (with something copied) Paste.
private struct KeyboardStripEditView: View {
    let edit: KeyboardEditActions

    var body: some View {
        HStack(spacing: 6) {
            KeyboardStripEditButton(systemImage: "scissors",
                                    title: String(localized: "Cut", comment: "Keyboard button: cut the selected text"),
                                    action: edit.onCut)
            KeyboardStripEditButton(systemImage: edit.justCopied ? "checkmark" : "doc.on.doc",
                                    title: edit.justCopied
                                        ? String(localized: "Copied", comment: "Keyboard button, just after copying the selected text")
                                        : String(localized: "Copy", comment: "Keyboard button: copy the selected text"),
                                    action: edit.onCopy)
            if edit.canPaste {
                KeyboardStripEditButton(systemImage: "doc.on.clipboard",
                                        title: String(localized: "Paste", comment: "Keyboard button: paste what was copied"),
                                        action: edit.onPaste)
            }
        }
        .accessibilityElement(children: .contain)
    }
}

/// After copying a link "Paste link", after Cut "Paste"; or ✕.
private struct KeyboardStripPasteOfferView: View {
    @Environment(\.keyboardPalette) private var palette
    let offer: KeyboardPasteOffer
    let onPaste: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: onPaste) {
                HStack(spacing: 7) {
                    Image(systemName: offer == .link ? "link" : "doc.on.clipboard")
                        .font(.system(size: 14, weight: .semibold))
                    Group {
                        if offer == .link {
                            Text("Paste link", comment: "Keyboard button after copying a link: paste it")
                        } else {
                            Text("Paste", comment: "Keyboard button: paste what was copied")
                        }
                    }
                    .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(KeyboardReplyFill.color(dark: palette.isDark), in: Capsule())
                .frame(height: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(KeyPressStyle())
            KeyboardStripCloseButton(label: String(localized: "Not now"), action: onDismiss)
        }
    }
}

/// One of Cut, Copy, Paste: plain like a key.
private struct KeyboardStripEditButton: View {
    @Environment(\.keyboardPalette) private var palette
    let systemImage: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: systemImage).font(.system(size: 14, weight: .semibold))
                Text(title).font(.system(size: 14, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            }
            .foregroundStyle(palette.keyText)
            .frame(maxWidth: .infinity)
            .frame(height: 36)
            .background(palette.keyFace, in: Capsule())
            .overlay(Capsule().stroke(palette.keyEdge.opacity(0.35), lineWidth: 0.5))
            .frame(height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
    }
}

/// A round icon button like a key (Paste in the copied-message offer).
private struct KeyboardStripIconButton: View {
    @Environment(\.keyboardPalette) private var palette
    let systemImage: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(palette.keyText)
                .frame(width: 36, height: 36)
                .background(palette.keyFace, in: Circle())
                .overlay(Circle().stroke(palette.keyEdge.opacity(0.35), lineWidth: 0.5))
                .frame(height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(label)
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
            .background(isFilled ? AnyShapeStyle(KeyboardReplyFill.color(dark: palette.isDark)) : AnyShapeStyle(palette.keyFace),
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
                    .background(KeyboardReplyFill.color(dark: palette.isDark), in: Capsule())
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
            KivoFace(mood: .work, size: 44)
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
            if applied.note == nil {
                KivoFace(mood: .done, size: 44)
            } else {
                Image(systemName: "info.circle.fill").font(.system(size: 15)).foregroundStyle(palette.accent)
            }
            if let note = applied.note {
                Text(note)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(palette.keyText)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            } else {
                Text("\(applied.title) applied", comment: "Keyboard status after a tool changed the text, e.g. 'Improve applied' or 'Reply applied'")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(palette.keyText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
            }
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
            KivoFace(mood: .oops, size: 44)
            Text(KeyboardErrorText.make(error))
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(palette.keyText)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
            Spacer(minLength: 4)
            if let onSwitch {
                Button(action: onSwitch) {
                    Text("Switch", comment: "Button after an error with the user's own AI key: choose another AI (e.g. KIVO AI)")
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

/// The K ✦ button at the right end of the strip that slides the AI panel in.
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
            KeySparkIcon(color: palette.sideTabIcon)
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

/// Own key and KIVO AI errors use their short form in the keyboard.
enum KeyboardErrorText {
    static func make(_ error: Error) -> String {
        (error as? OwnKeyError)?.shortMessage ?? (error as? APIError)?.shortMessage ?? error.localizedDescription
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
    var spaceTitle: String? = nil
    var keyHints: [String: String] = [:]
    var accents: [String: [String]] = [:]
    var letterLanguage: TypingLanguage? = nil
    let onKey: (KeyKind) -> Void
    let onMoveCursor: (Int) -> Void
    var onDeleteWord: () -> Void = {}
    /// The text before the cursor (for next-letter prediction).
    var context: () -> String = { "" }
    /// Swipe typing is on (only the English letters use it).
    var swipes = false
    var onSwipe: ([String]) -> Void = { _ in }
    /// Space around the keys that still counts as touching the nearest key,
    /// like iOS's keyboard: a fast tap just past an edge key, or just above
    /// the top row, types that key instead of being lost.
    var insets = EdgeInsets()

    static let keyHeight: CGFloat = 42
    private let keyGap: CGFloat = 6
    private let rowGap: CGFloat = 11

    @Environment(\.keyboardPalette) private var palette
    /// Keys held down right now (drawn pressed, letters show their preview).
    @State private var pressed: Set<String> = []
    @State private var cursorMode = false
    /// A held letter's accents, drawn above it.
    @State private var accentPopup: KeyAccentPopup?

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
                        spaceTitle: spaceTitle,
                        hint: hint(for: frame.key),
                        isPressed: pressed.contains(frame.key.id),
                        cursorMode: cursorMode,
                        onKey: onKey
                    )
                    .equatable()
                    .offset(x: frame.rect.minX, y: frame.rect.minY)
                    .zIndex(pressed.contains(frame.key.id) ? 1 : 0)   // the preview sits above other keys
                }
                if let accentPopup {
                    KeyAccentPopupView(popup: accentPopup, capitals: layer == .letters && shift != .off)
                        .zIndex(1.5)
                }
                // Every touch goes through here (see KeyTouchSurface).
                KeyTouchSurface(frames: frames, onKey: onKey, onMoveCursor: onMoveCursor,
                                onDeleteWord: onDeleteWord,
                                letterModel: LetterModel.forTyping(letterLanguage ?? KeyboardPersonalization.profile.typing),
                                context: context, onPressedChange: { keys, cursor in
                    pressed = keys
                    if cursor != cursorMode { cursorMode = cursor }
                }, swipes: swipes && layer == .letters, onSwipe: onSwipe,
                                trailColor: UIColor(palette.accent),
                                accents: accents,
                                onAccentsChange: { accentPopup = $0 })
                .frame(width: geo.size.width, height: geo.size.height)
                .zIndex(2)
            }
        }
        .frame(height: Self.keyHeight * 4 + rowGap * 3 + insets.top + insets.bottom)
        // The touch layer plays the haptic when the trackpad starts.
        .animation(.easeOut(duration: 0.15), value: cursorMode)
    }

    private func hint(for key: KeyboardKey) -> String? {
        guard case .character(let character) = key.kind else { return nil }
        return keyHints[character]
    }

    /// Where each key sits: rows top to bottom, keys sized by their weight,
    /// the home row inset by half a key on each side.
    private func keyFrames(width fullWidth: CGFloat) -> [KeyFrame] {
        var frames: [KeyFrame] = []
        let width = fullWidth - insets.leading - insets.trailing
        for (rowIndex, row) in rows.enumerated() {
            let weights = row.keys.map(\.weight).reduce(0, +) + row.inset * 2
            let unit = (width - CGFloat(row.keys.count - 1) * keyGap) / CGFloat(weights)
            var x = insets.leading + unit * CGFloat(row.inset)
            let y = insets.top + CGFloat(rowIndex) * (Self.keyHeight + rowGap)
            for key in row.keys {
                let keyWidth = unit * CGFloat(key.weight)
                frames.append(KeyFrame(key: key, rect: CGRect(x: x, y: y, width: keyWidth, height: Self.keyHeight)))
                x += keyWidth + keyGap
            }
        }
        return frames
    }
}

/// The accents of a held letter in a row above it, the one under the finger
/// highlighted (like iOS's own keyboard).
private struct KeyAccentPopupView: View {
    @Environment(\.keyboardPalette) private var palette
    let popup: KeyAccentPopup
    /// Shift is on: show capitals (É), which is what will be typed.
    let capitals: Bool

    var body: some View {
        let bounds = popup.cells.reduce(CGRect.null) { $0.union($1) }
        let pad: CGFloat = 4
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(palette.keyFace)
                .shadow(color: .black.opacity(0.3), radius: 5, x: 0, y: 2)
                .frame(width: bounds.width + pad * 2, height: bounds.height + pad * 2)
            ForEach(popup.options.indices, id: \.self) { i in
                let cell = popup.cells[i]
                let isSelected = i == popup.selected
                Text(verbatim: capitals ? popup.options[i].uppercased() : popup.options[i])
                    .font(.system(size: 24))
                    .foregroundStyle(isSelected ? Color.white : palette.keyText)
                    .frame(width: cell.width - 2, height: cell.height - 2)
                    .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(isSelected ? palette.accent : Color.clear))
                    .offset(x: cell.minX - bounds.minX + pad + 1, y: cell.minY - bounds.minY + pad + 1)
            }
        }
        .offset(x: bounds.minX - pad, y: bounds.minY - pad)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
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
    var spaceTitle: String? = nil
    /// The phonetic letter, small in the corner (the English letter stays the main one).
    var hint: String? = nil
    let isPressed: Bool
    let cursorMode: Bool
    /// For VoiceOver; touches come through KeyTouchSurface.
    let onKey: (KeyKind) -> Void

    static func == (a: KeyCapView, b: KeyCapView) -> Bool {
        a.key == b.key && a.width == b.width && a.layer == b.layer && a.shift == b.shift
            && a.returnKeyTitle == b.returnKeyTitle && a.spaceTitle == b.spaceTitle && a.hint == b.hint
            && a.isPressed == b.isPressed && a.cursorMode == b.cursorMode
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
            .overlay(alignment: .topTrailing) {
                if let hint, !cursorMode {
                    Text(verbatim: hint)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(palette.functionText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.top, 2)
                        .padding(.trailing, 4)
                        .frame(maxWidth: width * 0.6, alignment: .trailing)
                        .allowsHitTesting(false)
                }
            }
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
        return Self.caption(character, layer: layer, shift: shift)
    }

    /// The letter as drawn: capital with shift. (iOS draws a Sinhala vowel
    /// sign on its own on a dotted circle, ◌ා, by itself.)
    private static func caption(_ character: String, layer: KeyboardLayer, shift: ShiftState) -> String {
        layer == .letters && shift != .off ? character.uppercased() : character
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
            // Sinhala letters are taller: a little smaller fits 11 to a row.
            Text(verbatim: Self.caption(character, layer: layer, shift: shift))
                .font(.system(size: layer != .letters ? 21 : (character.unicodeScalars.allSatisfy(\.isASCII) ? 23 : 20)))
                .minimumScaleFactor(0.6)
                .lineLimit(1)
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
        case .language(let label):
            // The language typing now, in its own script: EN / සිං.
            Text(verbatim: label)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(palette.functionText)
        case .space:
            if cursorMode {
                Label("Move cursor", systemImage: "arrow.left.and.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(palette.spaceText)
            } else if let spaceTitle {
                // With two languages, the space bar names the one typing (like Apple's).
                Text(verbatim: spaceTitle)
                    .font(.system(size: 15))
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
        case .language: return String(localized: "Switch typing language", comment: "VoiceOver label of the keyboard key that switches between English and Sinhala typing")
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

    /// The Gemini / ChatGPT / KIVO AI list, when it's open.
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
        // Pinned to the top: the header (back key and tabs) stays in the same
        // place on every tab, even if a tab's content is taller than the space.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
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
        // Scrolls, so the tiles keep room to breathe as situations are added.
        ScrollView(.vertical) {
            Grid(horizontalSpacing: 8, verticalSpacing: 8) {
                let all = WritingSituation.allCases
                ForEach(0..<((all.count + 3) / 4), id: \.self) { row in
                    GridRow {
                        ForEach(Array(all[(row * 4)..<min(row * 4 + 4, all.count)])) { situation in
                            tile(situation)
                        }
                    }
                }
            }
            .padding(.bottom, 8)
        }
        .scrollIndicators(.hidden)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func tile(_ situation: WritingSituation) -> some View {
        let running = isRunning && picked == situation
        return Button {
            picked = situation
            onPick(situation)
        } label: {
            VStack(spacing: 4) {
                Group {
                    if isLocked && !running {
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
            .frame(height: 54)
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
                                .font(.system(size: 12.5, weight: .medium))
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
                    .stroke(isRunning ? (isFeatured ? palette.onAccent : palette.accentIcon) : (isFeatured ? .clear : palette.cardStroke),
                            lineWidth: isRunning ? 2 : 1)
            )
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(mode.title)
        .accessibilityHint("Rewrites the text in the field")
    }

    @ViewBuilder private var icon: some View {
        if isLocked && !isRunning {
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
/// an error, and on the right the KIVO AI / Gemini / ChatGPT switch.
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
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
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
        VStack(spacing: 6) {
            KeyboardReplyCard {
                // Scrolls if the keyboard is short, so the steps never push
                // the buttons or the tabs out of place.
                ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: 4) {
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
                    if case .data(.applied) = action {
                        KeyboardStatusView(action: action, onUndo: onUndo)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }

            HStack(spacing: 6) {
                KeyboardMessageActionButton(mode: .simplify, isLocked: isLocked, action: onSimplify)
                KeyboardMessageActionButton(mode: .translate, isLocked: isLocked, action: onTranslate)
            }
            if repliesAvailable {
                KeyboardSuggestRepliesButton(isLocked: isLocked, action: onSuggest)
            }
        }
    }
}

/// "Simplify" or "Translate" in the Reply tab: a white tile like the Rewrite
/// tools, the tool's icon in its soft colored square beside its name and
/// what it does.
private struct KeyboardMessageActionButton: View {
    @Environment(\.keyboardPalette) private var palette
    let mode: RefineMode
    let isLocked: Bool
    let action: () -> Void

    private var tool: QuickTool { mode == .translate ? .translateMessage : .simplifyMessage }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Group {
                    if isLocked {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(palette.accentIcon)
                    } else {
                        QuickToolIcon(tool: tool, size: 20)
                    }
                }
                .frame(width: 28, height: 28)
                .background(tool.iconTint(dark: palette.isDark).opacity(0.15),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(mode.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(palette.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(palette.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(palette.cardStroke, lineWidth: 1))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        }
        .buttonStyle(KeyPressStyle())
        .accessibilityLabel(KeyboardQuickToolLabel.make(tool))
    }
}

/// The fill of the keyboard's main AI buttons (Suggest replies, the copied-
/// message Reply offer, Fix): KIVO's flat violet, the same as the To
/// English tile, a little brighter on dark keyboards. White reads on both.
enum KeyboardReplyFill {
    static func color(dark: Bool) -> Color {
        Color(hex: dark ? 0x7C5CFF : 0x6D4AFF)
    }
}

/// The Reply tab's main action: a flat violet tile like the To English tile,
/// the Reply icon in a light square, the name and an arrow.
private struct KeyboardSuggestRepliesButton: View {
    @Environment(\.keyboardPalette) private var palette
    let isLocked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Group {
                    if isLocked {
                        Image(systemName: "lock.fill").font(.system(size: 13, weight: .semibold))
                    } else {
                        QuickToolIcon(tool: .reply, size: 20, color: .white)
                    }
                }
                .frame(width: 28, height: 28)
                .background(Color.white.opacity(0.2), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text("Suggest replies", comment: "Main button in the keyboard's Reply tab")
                    .font(.system(size: 14, weight: .bold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Spacer(minLength: 0)
                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .bold))
                    .opacity(0.9)
            }
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.trailing, 6)
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(KeyboardReplyFill.color(dark: palette.isDark),
                        in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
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
                    KivoFace(mood: .work, size: 48)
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
                    KivoFace(mood: .work, size: 48)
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
                    EngineIcon(engine: selected.engine, size: 12)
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
                         comment: "VoiceOver label of the AI switcher pill; the value is an AI name such as 'KIVO AI' or 'Gemini'"))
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

/// The AI's own mark: KIVO's K, or the unchanged Gemini or OpenAI logo
/// (black, or white on a dark keyboard, as OpenAI asks).
private struct EngineIcon: View {
    @Environment(\.keyboardPalette) private var palette
    let engine: AIEngine
    let size: CGFloat

    var body: some View {
        Group {
            switch engine {
            case .keyBrain:
                KeyLetter(height: size * 0.92, cursor: palette.textPrimary, arrow: palette.accentIcon)
            case .own(.gemini):
                IconImages.image("engine.gemini").resizable().scaledToFit()
            case .own(.openAI):
                IconImages.image("engine.openai").renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(palette.isDark ? .white : .black)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// The open list: KIVO AI and each saved key, with its model.
struct KeyboardEngineListView: View {
    @Environment(\.keyboardPalette) private var palette
    let engines: KeyboardEngines
    let onSelect: (AIEngine) -> Void

    var body: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(spacing: 4) {
                ForEach(engines.options) { option in
                    Button { onSelect(option.engine) } label: {
                        HStack(spacing: 10) {
                            EngineIcon(engine: option.engine, size: 18)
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
            KivoFace(mood: .work, size: 36).padding(.vertical, -3)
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
                if applied.note == nil {
                    KivoFace(mood: .done, size: 36).padding(.vertical, -3)
                } else {
                    Image(systemName: "info.circle.fill").font(.system(size: 12)).foregroundStyle(palette.accent)
                }
                if let note = applied.note {
                    Text(note)
                        .font(.system(size: 11, weight: .semibold)).foregroundStyle(palette.textSecondary)
                        .lineLimit(2).minimumScaleFactor(0.8)
                } else {
                    Text("\(applied.title) applied", comment: "Keyboard status after a tool changed the text, e.g. 'Improve applied' or 'Reply applied'")
                        .font(.system(size: 12, weight: .semibold)).foregroundStyle(palette.textSecondary)
                        .lineLimit(1)
                }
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
            KivoFace(mood: .oops, size: 36).padding(.vertical, -3)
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
