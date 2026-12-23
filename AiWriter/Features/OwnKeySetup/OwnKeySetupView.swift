//
//  OwnKeySetupView.swift
//  AiWriter — Features/OwnKeySetup
//

import SwiftUI

struct OwnKeySetupView: View {

    @StateObject private var viewModel: OwnKeySetupViewModel

    init(onFinish: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: OwnKeySetupViewModel(onFinish: onFinish))
    }

    var body: some View {
        VStack(spacing: 0) {
            OwnKeySetupTopBar(step: viewModel.viewState.step,
                              isChecking: viewModel.viewState.isChecking,
                              onBack: viewModel.back,
                              onLater: viewModel.askToLeave)

            ScrollViewReader { proxy in
            ScrollView {
                OwnKeySetupStepView(
                    viewState: viewModel.viewState,
                    draftKey: Binding(get: { viewModel.viewState.draftKey }, set: viewModel.updateDraft),
                    onPlayVideo: {
                        withAnimation(.easeInOut(duration: 0.3)) { proxy.scrollTo(OwnKeySetupStepView.videoID, anchor: .center) }
                    },
                    onPaste: viewModel.paste,
                    onToggleVisibility: viewModel.toggleKeyVisibility,
                    onSubmit: viewModel.submit
                )
                .padding(.horizontal, 20)
                .padding(.vertical, 20)
                .id(viewModel.viewState.step)
                .transition(.opacity)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                OwnKeySetupActionsView(viewState: viewModel.viewState,
                                       onStep: viewModel.go,
                                       onOpenKeyPage: viewModel.openKeyPage,
                                       onOtherKey: { viewModel.viewState.showsOtherKeys = true },
                                       onSubmit: viewModel.submit,
                                       onFinish: viewModel.finish)
            }
            }
        }
        .background(GlassBackdrop())
        .animation(.easeInOut(duration: 0.25), value: viewModel.viewState.step)
        .sensoryFeedback(.success, trigger: viewModel.viewState.step) { _, step in step == .done }
        .inAppBrowser(url: keyPageURL, onDismiss: viewModel.keyPageClosed)
        .sheet(isPresented: $viewModel.viewState.showsOtherKeys, onDismiss: viewModel.otherKeysClosed) {
            OwnKeySetupOtherKeysSheet()
        }
        .alert(Text("KIVO needs a key to write", comment: "Asked when leaving the Own Key guide early"),
               isPresented: $viewModel.viewState.asksToLeave) {
            Button(String(localized: "Add it now", comment: "Stays in the Own Key guide"), role: .cancel) {}
            Button(String(localized: "Later", comment: "Leaves the Own Key guide; the key can be added in Settings")) { viewModel.finish() }
        } message: {
            Text("Without one, the AI tools won't work on your Own Key plan. You can add it anytime in Settings.",
                 comment: "Asked when leaving the Own Key guide early")
        }
        .preferredColorScheme(.light)
    }

    private var keyPageURL: Binding<URL?> {
        Binding(get: { viewModel.viewState.showsKeyPage ? AIProvider.gemini.keyPageURL : nil },
                set: { if $0 == nil { viewModel.viewState.showsKeyPage = false } })
    }
}

#Preview {
    OwnKeySetupView(onFinish: {})
}
