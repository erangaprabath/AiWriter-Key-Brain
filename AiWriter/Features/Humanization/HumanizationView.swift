//
//  HumanizationView.swift
//  AiWriter — Features/Humanization
//

import SwiftUI

struct HumanizationView: View {

    @StateObject private var viewModel = HumanizationViewModel()
    @ObservedObject private var workspace = WorkspaceStore.shared
    @FocusState private var focused: Bool

    private var hasText: Bool {
        !workspace.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                KeyboardDismissBackground()

                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 24) {
                            PageHeader(title: String(localized: "Humanize"),
                                       subtitle: String(localized: "Make AI-written text sound like a person wrote it."))

                            ComposerCard(
                                text: $workspace.text,
                                placeholder: String(localized: "Paste AI-written text here…"),
                                lines: 6...14,
                                isFocused: $focused,
                                onPaste: viewModel.paste
                            )

                            // How many free rewrites are left (hidden with a plan).
                            FreeRewritesNote()

                            WorkspaceResultSection(
                                state: viewModel.viewState.result,
                                primary: viewModel.useTextAction,
                                onRegenerate: viewModel.regenerate,
                                onDismiss: viewModel.dismissResult
                            )
                            .id(ResultAnchor.id)

                            HumanizeBenefitsView(benefits: viewModel.viewState.benefits)
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                        .padding(.bottom, 24)
                        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: viewModel.viewState.result.scrollKey)
                    }
                    .scrollDismissesKeyboard(.immediately)
                    .statusBarScrim()
                    .onChange(of: viewModel.viewState.result.scrollKey) { _, key in
                        guard key != "idle" else { return }
                        withAnimation(.easeInOut(duration: 0.35)) {
                            proxy.scrollTo(ResultAnchor.id, anchor: .top)
                        }
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                HumanizeActionBar(
                    isRunning: viewModel.viewState.result.runningMode == .humanize,
                    action: {
                        focused = false
                        viewModel.humanize()
                    }
                )
                .disabled(!hasText)
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

#Preview {
    HumanizationView()
}
