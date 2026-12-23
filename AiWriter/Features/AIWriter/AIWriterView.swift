//
//  AIWriterView.swift
//  AiWriter — Features/AIWriter
//
//  The Write tab: one editor where the result takes the place of the text. It
//  stays in place while every tool, in sections, scrolls under it.
//

import SwiftUI
import UniformTypeIdentifiers

struct AIWriterView: View {

    @StateObject private var viewModel = AIWriterViewModel()
    @StateObject private var speech = SpeechTranscriber()
    @ObservedObject private var workspace = WorkspaceStore.shared
    @ObservedObject private var subscriptions = SubscriptionManager.shared
    @FocusState private var focused: Bool
    @Environment(\.scenePhase) private var scenePhase

    @State private var showImporter = false
    @State private var showPaywall = false
    @State private var showKeyboardGuide = false
    /// They tapped a tool with nothing in the editor.
    @State private var needsText = false
    @Environment(\.dynamicTypeSize) private var typeSize
    /// Goes up when the character has something new to show.
    @State private var characterBeat = 0

    private var hasText: Bool {
        !workspace.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var isRepliesLoading: Bool {
        if case .loading = viewModel.viewState.replies { return true }
        return false
    }

    private var mood: KeyMood {
        switch viewModel.viewState.result {
        case .loading: return .work
        case .failure: return .oops
        case .data(let outcome):
            if isRepliesLoading { return .work }
            if focused || speech.isRecording { return .read }
            return outcome == .idle ? .idle : .done
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                KeyboardDismissBackground(isAnimated: true)

                GeometryReader { geo in
                    // On a short screen (landscape) or at accessibility text
                    // sizes there's no room to keep the top in place.
                    let isPinned = geo.size.height > 480 && !typeSize.isAccessibilitySize
                    VStack(spacing: 0) {
                        if isPinned {
                            top(maxLines: geo.size.height < 620 ? 5 : (geo.size.height < 760 ? 6 : 8))
                                // As tall as the text needs; the tools get the rest.
                                .fixedSize(horizontal: false, vertical: true)
                                .padding(.horizontal, 20)
                                .padding(.top, 8)
                                .zIndex(1)
                        }
                        tools(isPinned: isPinned)
                    }
                }
                // The keyboard slides over the tools; the editor doesn't move.
                .ignoresSafeArea(.keyboard)
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { await viewModel.loadSetup() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await viewModel.loadSetup() } }
            }
            .onChange(of: workspace.text) { _, text in
                viewModel.textChanged(text)
                needsText = false
                if focused { characterBeat += 1 }
            }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.pdf, .plainText, .text, .rtf, .utf8PlainText],
                          allowsMultipleSelection: false) { handleImport($0) }
            .sheet(isPresented: $viewModel.viewState.showLanguages) {
                LanguagePickerSheet { viewModel.translate(to: $0) }
            }
            .sheet(isPresented: $showPaywall) { PaywallView() }
            .sheet(isPresented: $showKeyboardGuide, onDismiss: { Task { await viewModel.loadSetup() } }) {
                KeyboardGuideView()
            }
            .onChange(of: speech.isRecording) { wasRecording, isRecording in
                if wasRecording && !isRecording {
                    workspace.append(speech.transcript)
                    speech.transcript = ""
                }
            }
        }
    }

    // MARK: - Top: the key, the editor and the main button

    private func top(maxLines: Int) -> some View {
        VStack(spacing: 0) {
            WriteHeader(mood: mood, beat: characterBeat,
                        isPro: subscriptions.isPro, onUpgrade: { showPaywall = true })
                // In front of the card it stands on.
                .zIndex(1)

            WriteEditorCard(
                text: $workspace.text,
                // The main tool's example: tap the button to try it on this.
                placeholder: viewModel.signature.example,
                isFocused: $focused,
                state: viewModel.viewState.result,
                melt: viewModel.viewState.melt,
                canUndo: viewModel.viewState.undo != nil,
                attachments: workspace.attachments,
                isRecording: speech.isRecording,
                transcript: speech.transcript,
                micError: speech.errorMessage,
                needsText: needsText,
                maxLines: maxLines,
                actions: editorActions
            )
            // Onboarding answers may have changed the main tool.
            .onAppear { workspace.refreshSample(viewModel.signature.example) }

            // Works with an empty editor too: it runs on the example.
            WriteMainButton(tool: viewModel.signature,
                            isRunning: viewModel.viewState.result.runningMode == viewModel.signature.mode) {
                focused = false
                viewModel.runSignature()
            }
            .disabled(viewModel.viewState.result.runningMode != nil)
            .padding(.top, 12)
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: viewModel.viewState.result.scrollKey)
    }

    // MARK: - Tools

    private func tools(isPinned: Bool) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if !isPinned { top(maxLines: 10) }
                    content
                }
                .padding(.horizontal, 20)
                .padding(.top, isPinned ? PinnedScrollFade.height : 8)
                .id(ResultAnchor.id)
                .padding(.bottom, 24)
            }
            .scrollDismissesKeyboard(.immediately)
            .modifier(PinnedScrollFade(isPinned: isPinned))
            .onChange(of: viewModel.viewState.result.scrollKey) { _, key in
                characterBeat += 1
                // With the editor in place, only an error needs scrolling to.
                guard key == "failure" || (!isPinned && key != "idle") else { return }
                scrollToTop(proxy)
            }
            .onChange(of: viewModel.viewState.showsReplies) { _, shows in
                if shows { scrollToTop(proxy) }
            }
        }
    }

    private func scrollToTop(_ proxy: ScrollViewProxy) {
        withAnimation(.easeInOut(duration: 0.35)) { proxy.scrollTo(ResultAnchor.id, anchor: .top) }
    }

    @ViewBuilder
    private var content: some View {
        let signature = viewModel.signature
        let running = viewModel.viewState.result.runningMode
        VStack(alignment: .leading, spacing: 14) {
            if case .failure(let error) = viewModel.viewState.result {
                ResultFailureCard(error: error, onRetry: viewModel.regenerate)
                    .transition(.opacity)
            }

            if viewModel.viewState.showsReplies {
                EditingRepliesSection(state: viewModel.viewState.replies, hasText: hasText,
                                      onSuggest: viewModel.suggestReplies, onUse: viewModel.useReply,
                                      onCopy: viewModel.copyReply, onClear: viewModel.clearReplies)
                    .transition(.opacity)
            }

            // How many free rewrites are left (hidden with a plan).
            FreeRewritesNote(isCompact: true)

            VStack(alignment: .leading, spacing: 28) {
                WriteToolsGrid(modes: viewModel.quickModes(without: signature), running: running) { mode in
                    withText { viewModel.run(mode) }
                }

                DashboardSetupBannerView(state: viewModel.viewState.setup, onOpen: { showKeyboardGuide = true })

                EditingTonesSection(running: running) { mode in
                    withText { viewModel.run(mode) }
                }

                EditingSituationsSection(running: viewModel.runningSituation,
                                         needsOwnKey: viewModel.viewState.needsOwnKey.situations) { situation in
                    withText { viewModel.compose(situation) }
                }

                DashboardTranslateRow(needsOwnKey: viewModel.viewState.needsOwnKey.translate,
                                      onSelect: { language in withText { viewModel.translate(to: language) } },
                                      onMore: { withText { viewModel.viewState.showLanguages = true } })

                // The replies themselves show at the top.
                if !viewModel.viewState.showsReplies {
                    EditingRepliesSection(state: .data(.none), hasText: true,
                                          needsOwnKey: viewModel.viewState.needsOwnKey.replies,
                                          onSuggest: { withText(viewModel.suggestReplies) },
                                          onUse: { _ in }, onCopy: { _ in }, onClear: {})
                }
            }
        }
        .disabled(running != nil)
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: viewModel.viewState.result.scrollKey)
        .animation(.spring(response: 0.4, dampingFraction: 0.9), value: viewModel.viewState.showsReplies)
    }

    /// Runs a tool on their text; with an empty editor, asks for text instead.
    private func withText(_ action: () -> Void) {
        guard hasText else {
            withAnimation(.easeOut(duration: 0.2)) { needsText = true }
            focused = true
            return
        }
        focused = false
        action()
    }

    private var editorActions: WriteEditorActions {
        WriteEditorActions(
            onPaste: viewModel.paste,
            onFile: { showImporter = true },
            onMic: { Task { await speech.toggle() } },
            onClear: { withAnimation(.easeOut(duration: 0.2)) { viewModel.clear() } },
            onCopy: viewModel.copyText,
            onUndo: { withAnimation(.easeOut(duration: 0.2)) { viewModel.undo() } },
            onRegenerate: {
                focused = false
                viewModel.regenerate()
            },
            onMeltFinished: viewModel.finishMelt,
            onRemoveAttachment: workspace.removeAttachment
        )
    }

    private func handleImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        let extracted = DocumentTextExtractor.extract(from: url)
        viewModel.importText(extracted, name: url.lastPathComponent)
    }
}

#Preview {
    AIWriterView()
}
