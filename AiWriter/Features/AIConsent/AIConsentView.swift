//
//  AIConsentView.swift
//  AiWriter — Features/AIConsent
//

import SwiftUI

struct AIConsentView: View {

    @StateObject private var viewModel: AIConsentViewModel
    @Environment(\.dismiss) private var dismiss

    /// Called after either choice (onboarding advances; sheets also dismiss).
    private let onFinish: (() -> Void)?

    init(context: AIConsentContext, onFinish: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: AIConsentViewModel(context: context))
        self.onFinish = onFinish
    }

    var body: some View {
        ZStack {
            AIConsentBackgroundView()

            ScrollView {
                VStack(spacing: 28) {
                    AIConsentHeaderView()
                    AIConsentServicesView(services: viewModel.viewState.services)
                    AIConsentPointsView(points: viewModel.viewState.points)
                    AIConsentPolicyLink()
                }
                .padding(.horizontal, 24)
                .padding(.top, 40)
                .padding(.bottom, 16)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) {
                AIConsentActionsView(
                    primaryTitle: viewModel.viewState.primaryTitle,
                    secondaryTitle: viewModel.viewState.secondaryTitle,
                    isSecondaryDestructive: viewModel.viewState.isSecondaryDestructive,
                    asksAgreement: viewModel.viewState.asksAgreement,
                    onAllow: { viewModel.allow(); finish() },
                    onDecline: { viewModel.decline(); finish() }
                )
            }
        }
        .interactiveDismissDisabled(viewModel.viewState.context == .onboarding)
        .preferredColorScheme(.light)
    }

    private func finish() {
        if let onFinish { onFinish() }
        if viewModel.viewState.context == .settings { dismiss() }
    }
}

#Preview {
    AIConsentView(context: .onboarding)
}
