//
//  SettingsView.swift
//  AiWriter — Features/Settings
//

import SwiftUI
import MessageUI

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
    @State private var showKeyboardLanguages = false
    @State private var showSupportMail = false
    @State private var showSupportCopied = false
    @State private var showEmailCopied = false
    @State private var showPaymentReminders = false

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
                        .alert(String(localized: "Paste without asking", comment: "Settings row: stop iOS's Allow Paste question for Key Brain"),
                               isPresented: $showPasteHelp) {
                            Button(String(localized: "Open iOS Settings")) { viewModel.openSystemSettings() }
                            Button(String(localized: "Not now"), role: .cancel) {}
                        } message: {
                            Text("iOS asks before Key Brain reads a message you copied. To stop asking, open iOS Settings, tap Paste from Other Apps and choose Allow.",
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

                    SettingsGroup(title: String(localized: "Language", comment: "Settings section title"),
                                  footnote: String(localized: "Use Key Brain in any language, even if your iPhone is set to another. The keyboard switches too. English spelling is used for AI results and the keyboard's suggestions.")) {
                        SettingsLanguageSectionView(state: viewModel.viewState.language,
                                                    onOpen: { showLanguage = true },
                                                    onChooseSpelling: viewModel.chooseEnglishSpelling)
                    }

                    SettingsGroup(title: String(localized: "Privacy", comment: "Settings section title"),
                                  footnote: String(localized: "Text is sent to Google (Gemini) or OpenAI (ChatGPT) only when you use an AI tool.",
                                                    comment: "Settings footnote under AI processing")) {
                        SettingsAIConsentRow(status: consent.status) { showConsent = true }
                    }

                    SettingsOwnKeyGroup(state: viewModel.viewState.ownKey) { showOwnKey = true }

                    SettingsGroup(title: String(localized: "Subscription", comment: "Settings section title"),
                                  footnote: String(localized: "Apple handles payments and refunds. A refund request goes to Apple, who usually answers within 48 hours.",
                                                   comment: "Settings footnote under Subscription")) {
                        SettingsRow(icon: "creditcard", title: String(localized: "Manage subscription", comment: "Settings row: Apple's subscription page"),
                                    trailing: .external) {
                            openURL(AppLinks.manageSubscriptions)
                        }
                        .accessibilityIdentifier("settings.manageSubscription")
                        SettingsDivider()
                        SettingsRow(icon: "bell.badge", title: String(localized: "Payment reminders", comment: "Settings row: reminders before a trial ends or a plan renews"),
                                    value: ReminderSettings.current.isOn ? String(localized: "On") : String(localized: "Off"),
                                    trailing: .chevron) {
                            showPaymentReminders = true
                        }
                        .accessibilityIdentifier("settings.paymentReminders")
                        SettingsDivider()
                        SettingsRow(icon: "arrow.uturn.backward.circle", title: String(localized: "Request a refund", comment: "Settings row: ask Apple for a refund"),
                                    trailing: .external) {
                            Task { await RefundRequest.start(openURL: openURL) }
                        }
                        .accessibilityIdentifier("settings.requestRefund")
                    }

                    SettingsGroup(title: String(localized: "About", comment: "Settings section title"),
                                  footnote: String(localized: "Contact support adds your app version, plan, keyboard setup and last error to the email, so we can help faster. Never your text or keys. Press and hold the address to copy it.",
                                                   comment: "Settings footnote under About")) {
                        SettingsRow(icon: "envelope", title: String(localized: "Contact support", comment: "Settings row: email Key Brain support"),
                                    trailing: .chevron, action: contactSupport)
                            .accessibilityIdentifier("settings.contactSupport")
                        SettingsDivider()
                        SettingsRow(icon: "at", title: AppLinks.supportEmail, trailing: .external) {
                            SupportEmail.open(subject: SupportReport.subject, with: openURL) { showEmailCopied = true }
                        }
                        .contextMenu {
                            Button(String(localized: "Copy email address"), systemImage: "doc.on.doc") {
                                UIPasteboard.general.string = AppLinks.supportEmail
                            }
                        }
                        .accessibilityLabel(String(localized: "Email support at \(AppLinks.supportEmail)",
                                                   comment: "The argument is the support email address"))
                        .accessibilityIdentifier("settings.supportEmail")
                        SettingsDivider()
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
            .supportEmailCopiedAlert(isPresented: $showEmailCopied)
            .sheet(isPresented: $showSupportMail) {
                SupportMailView().ignoresSafeArea()
            }
            .alert(String(localized: "Details copied", comment: "Alert title: support details were copied"),
                   isPresented: $showSupportCopied) {
                Button(String(localized: "OK"), role: .cancel) {}
            } message: {
                Text("No mail app is set up. Paste the details into an email to \(AppLinks.supportEmail).",
                     comment: "The argument is the support email address")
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
            .navigationDestination(isPresented: $showKeyboardLanguages) {
                KeyboardLanguagesView()
                    .onDisappear(perform: viewModel.loadKeyboard)
            }
            .navigationDestination(isPresented: $showQuickTools) {
                QuickToolsView()
                    .onDisappear(perform: viewModel.loadKeyboard)
            }
            .navigationDestination(isPresented: $showPaymentReminders) {
                PaymentRemindersView()
            }
            .navigationDestination(isPresented: $showOwnKey) {
                OwnKeyView()
                    .onDisappear(perform: viewModel.loadOwnKey)
            }
        }
    }

    /// Apple Mail's composer if Mail is set up; otherwise the default mail app
    /// through a mailto: link; with no mail app at all, the details are copied.
    private func contactSupport() {
        if MFMailComposeViewController.canSendMail() {
            showSupportMail = true
        } else if let url = SupportReport.mailtoURL {
            openURL(url) { accepted in
                if !accepted { copySupportDetails() }
            }
        } else {
            copySupportDetails()
        }
    }

    private func copySupportDetails() {
        UIPasteboard.general.string = SupportReport.details
        showSupportCopied = true
    }
}

#Preview {
    SettingsView()
}
