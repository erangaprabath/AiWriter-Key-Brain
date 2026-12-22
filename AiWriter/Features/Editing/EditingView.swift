//
//  EditingView.swift
//  AiWriter — Features/Editing
//

import SwiftUI

struct EditingView: View {

    @StateObject private var viewModel = EditingViewModel()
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
                            PageHeader(title: String(localized: "Tools", comment: "Title of the Tools tab"),
                                       subtitle: String(localized: "Every Key Brain tool, the same as on the keyboard."))

                            ComposerCard(
                                text: $workspace.text,
                                lines: 3...8,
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

                            Group {
                                EditingToolsSection(
                                    running: viewModel.viewState.result.runningMode,
                                    onSelect: run
                                )

                                EditingTonesSection(
                                    running: viewModel.viewState.result.runningMode,
                                    onSelect: run
                                )

                                EditingSituationsSection(
                                    running: viewModel.viewState.runningSituation,
                                    onSelect: { situation in
                                        focused = false
                                        viewModel.compose(situation)
                                    }
                                )
                            }
                            .disabled(!hasText)

                            EditingRepliesSection(
                                state: viewModel.viewState.replies,
                                hasText: hasText,
                                onSuggest: {
                                    focused = false
                                    viewModel.suggestReplies()
                                },
                                onUse: viewModel.useReply,
                                onCopy: viewModel.copyReply,
                                onClear: viewModel.clearReplies
                            )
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
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func run(_ mode: RefineMode) {
        focused = false
        viewModel.run(mode)
    }
}

#Preview {
    EditingView()
}
