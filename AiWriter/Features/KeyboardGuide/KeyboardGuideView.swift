//
//  KeyboardGuideView.swift
//  AiWriter — Features/KeyboardGuide
//

import SwiftUI

struct KeyboardGuideView: View {

    @StateObject private var viewModel = KeyboardGuideViewModel()
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    /// Set during first launch: shows "Skip" / "Continue" and calls this
    /// instead of dismissing a sheet.
    private let onFinish: (() -> Void)?

    init(onFinish: (() -> Void)? = nil) {
        self.onFinish = onFinish
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    ScreenHeader(
                        pill: String(localized: "Setup guide"),
                        title: String(localized: "Add the Key Brain keyboard"),
                        subtitle: String(localized: "Use Key Brain's AI tools in every app — Messages, Mail, WhatsApp and more.")
                    )

                    KeyboardGuideStatusSectionView(state: viewModel.viewState.status)

                    KeyboardGuideStepsView(steps: viewModel.viewState.content.steps)

                    KeyboardGuideFullAccessView(uses: viewModel.viewState.content.fullAccessUses,
                                                neverCollected: viewModel.viewState.content.neverCollected)

                    OpenSettingsButton(action: viewModel.openSettings)

                    KeyboardGuideTipsView(tips: viewModel.viewState.content.tips)

                    if let onFinish {
                        KeyboardGuideContinueButton(action: onFinish)
                    }
                }
                .padding(20)
            }
            .background(Theme.canvas)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(onFinish == nil ? "Done" : "Skip") { finish() }
                }
            }
            .task { await viewModel.watch() }
            .onChange(of: scenePhase) { _, phase in
                // Re-check after the user returns from the Settings app.
                if phase == .active { Task { await viewModel.load() } }
            }
        }
    }

    private func finish() {
        if let onFinish { onFinish() } else { dismiss() }
    }
}

#Preview {
    KeyboardGuideView()
}
