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

    /// Pass a view model only for previews and tests; the default uses the
    /// real Keychain store and key check.
    /// `provider` opens straight on that tab (onboarding's free Gemini key guide).
    init(viewModel: OwnKeyViewModel? = nil, provider: AIProvider? = nil) {
        _viewModel = StateObject(wrappedValue: viewModel ?? OwnKeyViewModel(startProvider: provider))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                OwnKeyHeaderView()

                OwnKeyEnginesView(state: viewModel.viewState.engines, onSelect: viewModel.selectEngine)

                OwnKeyProviderPicker(tabs: viewModel.viewState.tabs,
                                     selected: viewModel.viewState.provider,
                                     onSelect: viewModel.select)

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
                        onOpenKeyPage: { openURL(viewModel.viewState.provider.keyPageURL) },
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
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle("Your own AI key")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.loadUsage() }
        }
    }
}

#Preview {
    NavigationStack { OwnKeyView() }
}
