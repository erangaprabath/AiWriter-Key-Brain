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
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var showIntro = false
    @State private var showPaywall = false
    @State private var showConsent = false
    @State private var showOwnKey = false
    @State private var showLanguage = false
    @State private var showSupportMail = false
    @State private var showSupportCopied = false
    @State private var showEmailCopied = false
    @State private var showPaymentReminders = false

    var body: some View {
        NavigationStack {
            // In the tab bar: the same big title as Keyboard.
            FixedHeaderScrollView(title: showsDone ? nil : String(localized: "Settings")) {
                VStack(alignment: .leading, spacing: 28) {
                    ProfileView()

                    if !TestBuild.isActive {
                        PaywallEntryCard(isPro: subscriptions.isPro, isOwnKey: subscriptions.hasOwnKeyPlan,
                                         trialEnds: subscriptions.trialEndDate) { showPaywall = true }
                    }

                    SettingsGroup(title: String(localized: "Language", comment: "Settings section title"),
                                  footnote: String(localized: "Use KIVO in any language, even if your iPhone is set to another. The keyboard switches too. English spelling is used for AI results and the keyboard's suggestions.")) {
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
                        SettingsRow(icon: "envelope", title: String(localized: "Contact support", comment: "Settings row: email KIVO support"),
                                    trailing: .chevron, action: contactSupport)
                            .accessibilityIdentifier("settings.contactSupport")
                        SettingsDivider()
                        SettingsRow(icon: "at", title: AppLinks.supportEmail, trailing: .external) {
                            SupportEmail.open(subject: SupportReport.subject, with: openURL) { showEmailCopied = true }
                        }
                        // On one line: wrapped, it gets a hyphen that isn't in the address.
                        .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                        .minimumScaleFactor(typeSize.isAccessibilitySize ? 1 : 0.6)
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
                .padding(.top, showsDone ? 20 : 0)
                .padding(.bottom, 20)
            }
            .background(GlassBackdrop())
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
