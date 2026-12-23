//
//  KeyboardView.swift
//  KeyboardUI (shared)
//
//  Two styles, chosen in the app's Settings:
//  • Typing + AI — a full keyboard with one-tap tools above the keys; the
//    side tab slides in the panel with every tool.
//  • AI only — the AI panel on its own.
//  Tapping any tool rewrites the field in place, with Undo.
//

import SwiftUI

struct KeyboardView: View {

    @ObservedObject var viewModel: KeyboardViewModel
    /// In the real keyboard, every theme sits on iOS's own keyboard
    /// background so it blends with the system area around it (the 🌐 / 🎤
    /// strip and the rounded edge, which iOS draws and a keyboard can't recolor). The in-app
    /// preview has no system background, so it draws its own.
    var usesSystemBackdrop: Bool = false

    /// Light or dark like iOS's own keyboard for this text field. (SwiftUI's
    /// color scheme inside a keyboard extension doesn't see a field's dark
    /// keyboard request, so the view model works it out.)
    private var scheme: ColorScheme {
        viewModel.viewState.prefersDarkKeyboard ? .dark : .light
    }

    private var palette: KeyboardPalette {
        var palette = KeyboardPalette.resolve(viewModel.viewState.theme, colorScheme: scheme)
        // Every theme sits on iOS's own keyboard background (see KeyboardPalette).
        if usesSystemBackdrop { palette.base = .clear }
        return palette
    }

    /// A translation's title is a language menu; Simplify's isn't.
    private var translateLanguageAction: ((Language) -> Void)? {
        guard viewModel.viewState.messageResultIsTranslation else { return nil }
        let model = viewModel
        return { language in model.chooseTranslateLanguage(language) }
    }

    var body: some View {
        ZStack {
            if viewModel.viewState.style == .typingAndAI {
                KeyboardTypingView(
                    layer: viewModel.viewState.layer,
                    shift: viewModel.viewState.shift,
                    showsGlobeKey: viewModel.viewState.showsGlobeKey,
                    letters: viewModel.viewState.letters,
                    languageKey: viewModel.viewState.languageKey,
                    spaceTitle: viewModel.viewState.spaceTitle,
                    keyHints: viewModel.viewState.keyHints,
                    accents: viewModel.viewState.accents,
                    letterLanguage: viewModel.viewState.letterLanguage,
                    returnKeyTitle: viewModel.viewState.returnKeyTitle,
                    action: viewModel.viewState.action,
                    suggestions: viewModel.viewState.suggestions,
                    correction: viewModel.viewState.correction,
                    isTypingWord: viewModel.viewState.isTypingWord,
                    engineName: viewModel.viewState.ownEngineName,
                    canSwitchEngine: viewModel.viewState.canSwitchEngine,
                    offersReplyToCopy: viewModel.viewState.offersReplyToCopy,
                    onKey: viewModel.tap,
                    onSuggestion: viewModel.applySuggestion,
                    onMoveCursor: viewModel.moveCursor,
                    onDeleteWord: viewModel.deleteWordBackward,
                    typingContext: { viewModel.typingContext },
                    swipes: viewModel.viewState.swipes,
                    onSwipe: viewModel.typeSwiped,
                    edit: KeyboardEditActions(hasSelection: viewModel.viewState.hasSelection,
                                              canPaste: viewModel.viewState.canPaste,
                                              justCopied: viewModel.viewState.justCopied,
                                              pasteOffer: viewModel.viewState.pasteOffer,
                                              onCut: viewModel.cutSelection,
                                              onCopy: viewModel.copySelection,
                                              onPaste: viewModel.paste),
                    onApply: viewModel.apply,
                    onUndo: viewModel.undo,
                    onCancel: viewModel.cancel,
                    onClearStatus: viewModel.clearStatus,
                    onOpenPanel: viewModel.openPanel,
                    onOpenEngines: viewModel.openEngines,
                    onReplyToCopy: viewModel.replyToCopiedMessage,
                    onDismissReplyToCopy: viewModel.dismissReplyToCopy,
                    onSimplifyCopy: viewModel.simplifyCopiedMessageFromStrip,
                    onTranslateCopy: viewModel.translateCopiedMessageFromStrip,
                    onCompose: viewModel.compose,
                    repliesAvailable: viewModel.viewState.repliesAvailable,
                    possibleMistakes: viewModel.viewState.possibleMistakes,
                    onFixMistakes: viewModel.fixMistakes,
                    onDismissMistakes: viewModel.dismissMistakes,
                    showsEmoji: viewModel.viewState.showsEmoji,
                    recentEmoji: viewModel.viewState.recentEmoji,
                    onEmoji: viewModel.insertEmoji,
                    onCloseEmoji: viewModel.closeEmoji
                )
                // The panel has no background of its own (so it never draws
                // square corners past iOS's rounded keyboard edge); hide the
                // keys underneath while it's open instead.
                .opacity(viewModel.viewState.showsPanel ? 0 : 1)
                .allowsHitTesting(!viewModel.viewState.showsPanel)
                .accessibilityHidden(viewModel.viewState.showsPanel)
            }

            if viewModel.viewState.showsPanel {
                KeyboardAIPanel(
                    category: viewModel.viewState.category,
                    categories: viewModel.viewState.categories,
                    replies: viewModel.viewState.replies,
                    fieldText: viewModel.viewState.preview,
                    action: viewModel.viewState.action,
                    engineName: viewModel.viewState.ownEngineName,
                    engines: viewModel.viewState.engines,
                    isEnginePickerOpen: viewModel.viewState.isEnginePickerOpen,
                    showsBack: viewModel.viewState.style == .typingAndAI,
                    showsGlobe: viewModel.viewState.showsGlobeKey,
                    onBack: viewModel.closePanel,
                    onGlobe: viewModel.nextKeyboard,
                    onSelectCategory: viewModel.select,
                    onApply: viewModel.apply,
                    onUndo: viewModel.undo,
                    onToggleEnginePicker: viewModel.toggleEnginePicker,
                    onSelectEngine: viewModel.selectEngine,
                    onSuggestReplies: viewModel.suggestReplies,
                    onInsertReply: viewModel.insertReply,
                    onResetReplies: viewModel.resetReplies,
                    simplified: viewModel.viewState.simplified,
                    repliesAvailable: viewModel.viewState.repliesAvailable,
                    onSimplify: viewModel.simplifyCopiedMessage,
                    onCloseSimplify: viewModel.closeSimplify,
                    onTranslate: viewModel.translateCopiedMessage,
                    onRetryResult: viewModel.retryMessageResult,
                    resultTitle: viewModel.viewState.messageResultTitle,
                    onTranslateLanguage: translateLanguageAction,
                    onCompose: viewModel.compose
                )
                .transition(.move(edge: .trailing).combined(with: .opacity))
                .zIndex(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(palette.base.ignoresSafeArea())
        .environment(\.keyboardPalette, palette)
        .environment(\.colorScheme, scheme)
        .environment(\.keyboardAILocked, viewModel.viewState.aiLock != nil)
        // Words follow the language picked for KIVO; the keys keep the
        // QWERTY order (left to right) in every language, like iOS's own.
        .environment(\.locale, Locale(identifier: viewModel.viewState.languageCode))
        .environment(\.layoutDirection, .leftToRight)
    }
}
