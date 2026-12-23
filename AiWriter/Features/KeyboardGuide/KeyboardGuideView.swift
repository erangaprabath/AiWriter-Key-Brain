//
//  KeyboardGuideView.swift
//  AiWriter — Features/KeyboardGuide
//
//  Two short guides: add the keyboard, then allow Full Access. The first one
//  leads to the second; each can also be opened on its own from Settings.
//

import SwiftUI

struct KeyboardGuideView: View {

    @StateObject private var viewModel: KeyboardGuideViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    /// Set during first launch: shows "Skip" / "Continue" and calls this
    /// instead of dismissing a sheet.
    private let onFinish: (() -> Void)?

    /// `guide`: the one to open; nil opens the first one that isn't done.
    init(guide: KeyboardGuide? = nil, onFinish: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: KeyboardGuideViewModel(guide: guide))
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                KeyboardGuidePageView(guide: viewModel.viewState.guide,
                                      status: viewModel.viewState.status,
                                      content: viewModel.viewState.content,
                                      onConfirming: { viewModel.viewState.isConfirming = $0 })
                    .padding(20)
            }
            // A new page starts at its top.
            .id(viewModel.viewState.guide)
            .background(GlassBackdrop())
            .safeAreaInset(edge: .bottom) {
                if viewModel.viewState.showsControls {
                    KeyboardGuideControls(guide: viewModel.viewState.guide,
                                          status: viewModel.viewState.status,
                                          isFirstLaunch: onFinish != nil,
                                          onOpenSettings: viewModel.openSettings,
                                          onNext: viewModel.showFullAccess,
                                          onFinish: finish)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                if viewModel.viewState.canGoBack {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Back", systemImage: "chevron.backward", action: viewModel.back)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button(onFinish == nil ? "Done" : "Skip") { finish() }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.watch() }
            .onChange(of: scenePhase) { _, phase in
                // Re-check after the user returns from the Settings app.
                if phase == .active { Task { await viewModel.load() } }
            }
            .sensoryFeedback(.success, trigger: viewModel.viewState.isGuideDone) { _, done in done }
        }
    }

    private func finish() {
        if let onFinish { onFinish() } else { dismiss() }
    }
}

#Preview("Add the keyboard") {
    KeyboardGuideView(guide: .addKeyboard)
}
