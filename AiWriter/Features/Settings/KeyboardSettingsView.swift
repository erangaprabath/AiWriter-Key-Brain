//
//  KeyboardSettingsView.swift
//  AiWriter — Features/Settings
//
//  The Keyboard tab: everything that sets up or changes the keyboard. Uses
//  the same view model and rows as Settings. Its tools are in the Tools tab.
//

import SwiftUI

struct KeyboardSettingsView: View {

    @StateObject private var viewModel = SettingsViewModel()
    @Environment(\.scenePhase) private var scenePhase

    @State private var keyboardGuide: KeyboardGuide?
    @State private var showAppearance = false
    @State private var showPasteHelp = false
    @State private var confirmsClearLearned = false
    @State private var showTranslateLanguages = false
    @State private var showKeyboardLanguages = false

    private var setup: DashboardSetupState {
        switch viewModel.viewState.keyboard {
        case .loading: return .loading
        case .data(let keyboard): return .data(keyboard.status)
        case .failure(let error): return .failure(error)
        }
    }

    var body: some View {
        NavigationStack {
            FixedHeaderScrollView(title: String(localized: "Keyboard", comment: "Settings section title")) {
                VStack(alignment: .leading, spacing: 26) {
                    DashboardSetupBannerView(state: setup) { keyboardGuide = nextGuide }

                    SettingsGroup(title: String(localized: "Keyboard", comment: "Settings section title"),
                                  footnote: String(localized: "Tip: tap the violet K button on the keyboard for AI tools. Hold the globe key to switch keyboards.")) {
                        SettingsKeyboardSectionView(
                            state: viewModel.viewState.keyboard,
                            onOpenGuide: { keyboardGuide = $0 },
                            onOpenSystemSettings: viewModel.openSystemSettings,
                            onOpenAppearance: { showAppearance = true },
                            onPasteHelp: { showPasteHelp = true },
                            onTranslateLanguage: { showTranslateLanguages = true },
                            onKeyboardLanguages: { showKeyboardLanguages = true }
                        )
                        .sheet(isPresented: $showTranslateLanguages) {
                            TranslateLanguagePicker(selected: viewModel.translateLanguage) { language in
                                viewModel.chooseTranslateLanguage(language)
                                showTranslateLanguages = false
                            }
                        }
                        // iOS asks "Allow Paste?" each time the keyboard reads a copied
                        // message (Reply, Simplify). Only the user can turn that off.
                        .alert(String(localized: "Paste without asking", comment: "Settings row: stop iOS's Allow Paste question for KIVO"),
                               isPresented: $showPasteHelp) {
                            Button(String(localized: "Open iOS Settings")) { viewModel.openSystemSettings() }
                            Button(String(localized: "Not now"), role: .cancel) {}
                        } message: {
                            Text("iOS asks before KIVO reads a message you copied. To stop asking, open iOS Settings, tap Paste from Other Apps and choose Allow.",
                                 comment: "Paste from Other Apps and Allow are the names of the iOS setting and option for this app")
                        }
                    }

                    SettingsGroup(title: String(localized: "Typing", comment: "Settings section title: the keyboard's on/off switches")) {
                        SettingsTypingSectionView(
                            state: viewModel.viewState.keyboard,
                            onConvertsOnReturn: viewModel.setConvertsOnReturn,
                            onPredictsNextWord: viewModel.setPredictsNextWord,
                            onAutocorrects: viewModel.setAutocorrects,
                            onKeyTaps: viewModel.setKeyTaps,
                            onSwipeTyping: viewModel.setSwipeTyping,
                            onClearLearned: { confirmsClearLearned = true }
                        )
                        .confirmationDialog(String(localized: "Clear learned words?"),
                                            isPresented: $confirmsClearLearned, titleVisibility: .visible) {
                            Button(String(localized: "Clear learned words", comment: "Settings row: erase the words the keyboard learned from typing"),
                                   role: .destructive) { viewModel.clearLearnedWords() }
                        } message: {
                            Text("The keyboard forgets the words it learned from your typing. They're only on this iPhone.")
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .background(GlassBackdrop())
            .toolbar(.hidden, for: .navigationBar)
            .task { refresh() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refresh() }
            }
            .sheet(item: $keyboardGuide, onDismiss: refresh) { guide in
                KeyboardGuideView(guide: guide)
            }
            .navigationDestination(isPresented: $showAppearance) {
                KeyboardAppearanceView().onDisappear(perform: refresh)
            }
            .navigationDestination(isPresented: $showKeyboardLanguages) {
                KeyboardLanguagesView().onDisappear(perform: refresh)
            }
        }
    }

    /// Add the keyboard first, then Full Access.
    private var nextGuide: KeyboardGuide {
        if case .data(let status) = setup, status.isAdded { return .fullAccess }
        return .addKeyboard
    }

    private func refresh() {
        viewModel.loadKeyboard()
    }
}

#Preview {
    KeyboardSettingsView()
}
