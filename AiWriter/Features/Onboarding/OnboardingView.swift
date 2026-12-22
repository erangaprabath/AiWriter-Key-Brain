//
//  OnboardingView.swift
//  AiWriter — Features/Onboarding
//

import SwiftUI

struct OnboardingView: View {

    @StateObject private var viewModel: OnboardingViewModel
    @ObservedObject private var language = AppLanguageCenter.shared
    @State private var showLanguages = false

    init(onComplete: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: OnboardingViewModel(onComplete: onComplete))
    }

    var body: some View {
        ZStack {
            OnboardingBackgroundView()

            VStack(spacing: 0) {
                OnboardingTopBar(
                    languageName: AppLanguage.nativeName(language.code),
                    showsLanguage: viewModel.viewState.step != .language,
                    showsSkip: !viewModel.viewState.isLast,
                    onLanguage: { showLanguages = true },
                    onSkip: viewModel.skip
                )

                OnboardingProgressBar(count: viewModel.viewState.steps.count,
                                      index: viewModel.viewState.stepIndex)

                TabView(selection: stepBinding) {
                    ForEach(viewModel.viewState.steps) { step in
                        OnboardingStepPage(
                            step: step,
                            isActive: viewModel.viewState.step == step,
                            profile: viewModel.viewState.profile,
                            languages: viewModel.viewState.languages,
                            demo: viewModel.viewState.demo,
                            summary: viewModel.summary,
                            typingOptions: viewModel.typingOptions,
                            name: nameBinding,
                            onLanguage: viewModel.chooseLanguage,
                            onHelp: viewModel.toggleHelp,
                            onTyping: viewModel.chooseTyping,
                            tryRun: viewModel.viewState.tryRun,
                            asksAIConsent: viewModel.viewState.asksAIConsent,
                            tryActions: OnboardingTryActions(
                                onSelect: viewModel.selectTry,
                                onInput: viewModel.updateTryInput,
                                onRun: viewModel.runTry,
                                onEdit: viewModel.editTry,
                                onAllow: viewModel.allowAIAndTry,
                                onExample: viewModel.showTryExample
                            ),
                            onGoal: viewModel.toggleGoal,
                            onTone: viewModel.chooseTone,
                            quickToolLimitReached: viewModel.viewState.quickToolLimitReached,
                            onQuickTool: viewModel.toggleQuickTool,
                            aiKey: viewModel.viewState.aiKey,
                            onTranslate: viewModel.chooseTranslate,
                            onKeySetup: viewModel.openKeySetup,
                            onNext: viewModel.advance
                        )
                        .tag(step)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut(duration: 0.3), value: viewModel.viewState.step)

                OnboardingControls(
                    isFirst: viewModel.viewState.isFirst,
                    isLast: viewModel.viewState.isLast,
                    asksForKey: viewModel.viewState.asksForKey,
                    onBack: viewModel.back,
                    onNext: viewModel.advance,
                    onGetKey: { viewModel.openKeyPage(.gemini) }
                )
            }
        }
        .sensoryFeedback(.selection, trigger: viewModel.viewState.step)
        .onChange(of: viewModel.viewState.step) { _, _ in UIApplication.shared.endEditing() }
        .sheet(isPresented: $showLanguages) { LanguagePickerView() }
        // The AI keys screen, on Gemini (free key guide) or ChatGPT.
        .sheet(item: keySetupBinding, onDismiss: viewModel.keySetupClosed) { provider in
            NavigationStack {
                OwnKeyView(provider: provider, offersPaste: viewModel.viewState.keySetupOffersPaste)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { viewModel.keySetupClosed() }
                        }
                    }
            }
        }
        // Google AI Studio, inside the app (like Settings › AI keys). Closing it
        // opens the AI keys screen on "Paste your key".
        .inAppBrowser(url: keyPageURL, onDismiss: viewModel.keyPageClosed)
        .toolbar(.hidden, for: .navigationBar)
        .preferredColorScheme(.light)
    }

    private var stepBinding: Binding<OnboardingStep> {
        Binding(get: { viewModel.viewState.step }, set: { viewModel.goTo($0) })
    }

    /// The key page's address; Done leaves the provider for keyPageClosed to read.
    private var keyPageURL: Binding<URL?> {
        Binding(get: { viewModel.viewState.keyPageProvider?.keyPageURL }, set: { _ in })
    }

    private var keySetupBinding: Binding<AIProvider?> {
        Binding(get: { viewModel.viewState.keySetupProvider },
                set: { if $0 == nil { viewModel.keySetupClosed() } })
    }

    private var nameBinding: Binding<String> {
        Binding(get: { viewModel.profile.name }, set: { viewModel.setName($0) })
    }
}

#Preview {
    OnboardingView(onComplete: {})
}
