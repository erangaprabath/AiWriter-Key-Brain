//
//  AIWriterView.swift
//  AiWriter — Features/AIWriter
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

    private var hasText: Bool {
        !workspace.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        NavigationStack {
            ZStack {
                KeyboardDismissBackground()

                VStack(spacing: 0) {
                    DashboardTopBar(
                        greeting: viewModel.greeting,
                        isPro: subscriptions.isPro,
                        onUpgrade: { showPaywall = true }
                    )

                    ScrollViewReader { proxy in
                        ScrollView {
                            let signature = viewModel.signature
                            VStack(alignment: .leading, spacing: 24) {
                                DashboardSetupBannerView(
                                    state: viewModel.viewState.setup,
                                    onOpen: { showKeyboardGuide = true }
                                )

                                ComposerCard(
                                    text: $workspace.text,
                                    // The signature tool's example: tap the tool to try it on this.
                                    placeholder: signature.example,
                                    isFocused: $focused,
                                    attachments: workspace.attachments,
                                    onRemoveAttachment: workspace.removeAttachment,
                                    onPaste: viewModel.paste,
                                    onFile: { showImporter = true },
                                    onMic: { Task { await speech.toggle() } },
                                    isRecording: speech.isRecording,
                                    transcript: speech.transcript,
                                    micError: speech.errorMessage
                                )
                                // Onboarding answers may have changed the signature tool.
                                .onAppear { workspace.refreshSample(signature.example) }

                                // How many free rewrites are left (hidden with a plan).
                                FreeRewritesNote()

                                WorkspaceResultSection(
                                    state: viewModel.viewState.result,
                                    primary: viewModel.useTextAction,
                                    secondary: viewModel.humanizeAction,
                                    onRegenerate: viewModel.regenerate,
                                    onDismiss: viewModel.dismissResult
                                )
                                .id(ResultAnchor.id)

                                // Outside the disabled group: with an empty editor it runs on the example.
                                SignatureActionCard(
                                    tool: signature,
                                    isRunning: viewModel.viewState.result.runningMode == signature.mode,
                                    onConvert: {
                                        focused = false
                                        viewModel.runSignature()
                                    }
                                )

                                Group {
                                    DashboardQuickActions(
                                        modes: viewModel.quickModes(without: signature),
                                        running: viewModel.viewState.result.runningMode,
                                        onSelect: { mode in run(mode)() }
                                    )

                                    DashboardTranslateRow(
                                        onSelect: { language in
                                            focused = false
                                            viewModel.translate(to: language)
                                        },
                                        onMore: { viewModel.viewState.showLanguages = true }
                                    )
                                }
                                .disabled(!hasText)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 4)
                            .padding(.bottom, 24)
                            .animation(.spring(response: 0.4, dampingFraction: 0.9), value: viewModel.viewState.result.scrollKey)
                        }
                        .scrollDismissesKeyboard(.immediately)
                        .onChange(of: viewModel.viewState.result.scrollKey) { _, key in
                            guard key != "idle" else { return }
                            withAnimation(.easeInOut(duration: 0.35)) {
                                proxy.scrollTo(ResultAnchor.id, anchor: .top)
                            }
                        }
                    }
                }
            }
            .toolbar(.hidden, for: .navigationBar)
            .task { await viewModel.loadSetup() }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { Task { await viewModel.loadSetup() } }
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

    /// Dismisses the keyboard, then runs the tool.
    private func run(_ mode: RefineMode) -> () -> Void {
        {
            focused = false
            viewModel.run(mode)
        }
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
