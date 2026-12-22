//
//  OwnKeyView.swift
//  AiWriter — Features/OwnKey
//
//  Settings ▸ Your own AI key. Pushed onto the Settings navigation stack.
//

import SwiftUI

struct OwnKeyView: View {

    @StateObject private var viewModel: OwnKeyViewModel
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    /// Google AI Studio / OpenAI Platform, opened inside the app.
    @State private var showsKeyPage = false
    /// The key page was just open (onboarding opened it): show the "Paste
    /// your key" card straight away, once.
    private let offersPaste: Bool
    @State private var offeredPaste = false

    /// Pass a view model only for previews and tests; the default uses the
    /// real Keychain store and key check.
    /// `provider` opens straight on that tab (onboarding's free Gemini key guide).
    /// `offersPaste`: the user is back from the provider's key page (opened by
    /// onboarding), so the "Paste your key" card shows, as in Settings.
    init(viewModel: OwnKeyViewModel? = nil, provider: AIProvider? = nil, offersPaste: Bool = false) {
        _viewModel = StateObject(wrappedValue: viewModel ?? OwnKeyViewModel(startProvider: provider))
        self.offersPaste = offersPaste
    }

    private static let pasteCardID = "ownKey.pasteFromPage"

    /// Google AI Studio / OpenAI Platform while `showsKeyPage` is on.
    private var keyPageURL: Binding<URL?> {
        Binding(get: { showsKeyPage ? viewModel.viewState.provider.keyPageURL : nil },
                set: { if $0 == nil { showsKeyPage = false } })
    }

    var body: some View {
        ScrollViewReader { proxy in
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                OwnKeyHeaderView()

                OwnKeyEnginesView(state: viewModel.viewState.engines, onSelect: viewModel.selectEngine)

                OwnKeyProviderPicker(tabs: viewModel.viewState.tabs,
                                     selected: viewModel.viewState.provider,
                                     onSelect: viewModel.select)

                // Back from the key page: one tap pastes, checks and saves.
                if viewModel.viewState.offersPasteFromKeyPage {
                    OwnKeyPasteFromPageView(provider: viewModel.viewState.provider,
                                            onPaste: viewModel.pasteFromKeyPage,
                                            onOpenAgain: { showsKeyPage = true },
                                            onDismiss: viewModel.dismissPasteFromKeyPage)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .id(Self.pasteCardID)
                }

                OwnKeyConnectionView(
                    state: viewModel.viewState.connection,
                    save: viewModel.viewState.save,
                    models: viewModel.viewState.models,
                    form: OwnKeyFormInput(
                        draftKey: Binding(get: { viewModel.viewState.draftKey }, set: viewModel.updateDraft),
                        isKeyVisible: viewModel.viewState.isKeyVisible,
                        isReplacing: viewModel.viewState.isReplacing,
                        canSubmit: viewModel.viewState.canSubmit
                    ),
                    steps: viewModel.viewState.steps,
                    actions: OwnKeyActions(
                        onToggleVisibility: viewModel.toggleKeyVisibility,
                        onPaste: viewModel.paste,
                        onSubmit: viewModel.submit,
                        onCancelReplace: viewModel.cancelReplacing,
                        onUseKey: viewModel.useSelectedKey,
                        onSelectModel: viewModel.selectModel,
                        onRetryModels: viewModel.refreshModels,
                        onReplace: viewModel.startReplacing,
                        onRemove: viewModel.remove,
                        onOpenKeyPage: { showsKeyPage = true },
                        onRetry: viewModel.loadConnection
                    )
                )

                OwnKeyUsageSectionView(state: viewModel.viewState.usage,
                                       onOpenProvider: { openURL(viewModel.viewState.provider.usagePageURL) })

                OwnKeyNotesView(notes: viewModel.viewState.notes, provider: viewModel.viewState.provider)

                if !TestBuild.isActive {
                    OwnKeyPlanView(state: viewModel.viewState.plan)
                }
            }
            .padding(20)
        }
        // The user is usually scrolled down at "Open …" when they come back.
        .onChange(of: viewModel.viewState.offersPasteFromKeyPage) { _, offers in
            guard offers else { return }
            withAnimation(.easeOut(duration: 0.3)) { proxy.scrollTo(Self.pasteCardID, anchor: .top) }
        }
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle("Your own AI key")
        .navigationBarTitleDisplayMode(.inline)
        .animation(.easeOut(duration: 0.25), value: viewModel.viewState.offersPasteFromKeyPage)
        .inAppBrowser(url: keyPageURL, onDismiss: viewModel.keyPageClosed)
        .task { await viewModel.load() }
        .onAppear {
            guard offersPaste, !offeredPaste else { return }
            offeredPaste = true
            viewModel.keyPageClosed()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.loadUsage() }
        }
    }
}

#Preview {
    NavigationStack { OwnKeyView() }
}
