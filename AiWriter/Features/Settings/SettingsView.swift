//
//  SettingsView.swift
//  AiWriter — Features/Settings
//

import SwiftUI

struct SettingsView: View {

    @StateObject private var viewModel = SettingsViewModel()
    /// False in the tab bar (nothing to dismiss); true when shown as a sheet.
    var showsDone = true
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @ObservedObject private var consent = AIConsentCenter.shared
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    @State private var showIntro = false
    @State private var showPaywall = false
    @State private var showKeyboardGuide = false
    @State private var showAppearance = false
    @State private var showConsent = false
    @State private var showOwnKey = false
    @State private var showLanguage = false
    @State private var showQuickTools = false
    @State private var showPasteHelp = false
    @State private var confirmsClearLearned = false
    @State private var showTranslateLanguages = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    // In the tab bar: the same big title as Write, Tools and Humanize.
                    if !showsDone {
                        PageHeader(title: String(localized: "Settings"),
                                   subtitle: String(localized: "Your keyboard, language, privacy and AI keys.",
                                                    comment: "Subtitle under the Settings title"))
                            .padding(.bottom, -8)
                    }
                    if !TestBuild.isActive {
                        PaywallEntryCard(isPro: subscriptions.isPro, isOwnKey: subscriptions.hasOwnKeyPlan,
                                         trialEnds: subscriptions.trialEndDate) { showPaywall = true }
                    }

                    SettingsGroup(title: String(localized: "Keyboard", comment: "Settings section title"),
                                  footnote: String(localized: "Tip: tap the violet sparkle tab on the keyboard for AI tools. Hold the globe key to switch keyboards.")) {
                        SettingsKeyboardSectionView(
                            state: viewModel.viewState.keyboard,
                            onOpenGuide: { showKeyboardGuide = true },
                            onOpenSystemSettings: viewModel.openSystemSettings,
                            onOpenAppearance: { showAppearance = true },
                            onOpenQuickTools: { showQuickTools = true },
                            onPasteHelp: { showPasteHelp = true },
                            onClearLearned: { confirmsClearLearned = true },
                            onTranslateLanguage: { showTranslateLanguages = true },
                            onConvertsOnReturn: viewModel.setConvertsOnReturn
                        )
                        .sheet(isPresented: $showTranslateLanguages) {
                            TranslateLanguagePicker(selected: viewModel.translateLanguage) { language in
                                viewModel.chooseTranslateLanguage(language)
                                showTranslateLanguages = false
                            }
                        }
                        .confirmationDialog(String(localized: "Clear learned words?"),
                                            isPresented: $confirmsClearLearned, titleVisibility: .visible) {
                            Button(String(localized: "Clear learned words", comment: "Settings row: erase the words the keyboard learned from typing"),
                                   role: .destructive) { viewModel.clearLearnedWords() }
                        } message: {
                            Text("The keyboard forgets the words it learned from your typing. They're only on this iPhone.")
                        }
                        // iOS asks "Allow Paste?" each time the keyboard reads a copied
                        // message (Reply, Simplify). Only the user can turn that off.
                        .alert(String(localized: "Paste without asking", comment: "Settings row: stop iOS's Allow Paste question for Key Brain"),
                               isPresented: $showPasteHelp) {
                            Button(String(localized: "Open iOS Settings")) { viewModel.openSystemSettings() }
                            Button(String(localized: "Not now"), role: .cancel) {}
                        } message: {
                            Text("iOS asks before Key Brain reads a message you copied. To stop asking, open iOS Settings, tap Paste from Other Apps and choose Allow.",
                                 comment: "Paste from Other Apps and Allow are the names of the iOS setting and option for this app")
                        }
                    }

                    SettingsGroup(title: String(localized: "Language", comment: "Settings section title"),
                                  footnote: String(localized: "Use Key Brain in any language, even if your iPhone is set to another. The keyboard switches too.")) {
                        SettingsLanguageSectionView(state: viewModel.viewState.language) { showLanguage = true }
                    }

                    SettingsGroup(title: String(localized: "Privacy", comment: "Settings section title"),
                                  footnote: String(localized: "Text is sent to the AI service only when you tap a tool.")) {
                        SettingsAIConsentRow(status: consent.status) { showConsent = true }
                    }

                    SettingsOwnKeyGroup(state: viewModel.viewState.ownKey) { showOwnKey = true }

                    SettingsGroup(title: String(localized: "About", comment: "Settings section title")) {
                        SettingsRow(icon: "questionmark.circle", title: String(localized: "Help & support"), trailing: .external) {
                            openURL(AppLinks.support)
                        }
                        SettingsDivider()
                        SettingsRow(icon: "sparkles", title: String(localized: "Replay the intro"), trailing: .chevron) {
                            showIntro = true
                        }
                        SettingsDivider()
                        SettingsInfoSectionView(state: viewModel.viewState.info)
                    }

                    SettingsGroup(title: String(localized: "Legal", comment: "Settings section title")) {
                        SettingsLegalRows()
                    }

                    MadeInSriLankaFooter()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.leading, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, showsDone ? 20 : 8)
                .padding(.bottom, 20)
            }
            .statusBarScrim()
            .background(Theme.canvas.ignoresSafeArea())
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar(showsDone ? .visible : .hidden, for: .navigationBar)
            .toolbar {
                if showsDone {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Done") { dismiss() }
                    }
                }
            }
            .task { await viewModel.load() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { viewModel.loadKeyboard() }
            }
            .fullScreenCover(isPresented: $showIntro) {
                OnboardingView { showIntro = false }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .sheet(isPresented: $showLanguage, onDismiss: viewModel.loadLanguage) {
                LanguagePickerView()
            }
            .sheet(isPresented: $showConsent) {
                AIConsentView(context: .settings)
            }
            .sheet(isPresented: $showKeyboardGuide, onDismiss: viewModel.loadKeyboard) {
                KeyboardGuideView()
            }
            .navigationDestination(isPresented: $showAppearance) {
                KeyboardAppearanceView()
                    .onDisappear(perform: viewModel.loadKeyboard)
            }
            .navigationDestination(isPresented: $showQuickTools) {
                QuickToolsView()
                    .onDisappear(perform: viewModel.loadKeyboard)
            }
            .navigationDestination(isPresented: $showOwnKey) {
                OwnKeyView()
                    .onDisappear(perform: viewModel.loadOwnKey)
            }
        }
    }
}

#Preview {
    SettingsView()
}
