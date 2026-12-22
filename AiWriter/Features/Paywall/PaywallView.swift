//
//  PaywallView.swift
//  AiWriter — Features/Paywall
//

import SwiftUI

struct PaywallView: View {
    
    @StateObject private var viewModel: PaywallViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    
    private let isRequired: Bool
    /// Called once access is granted (purchase or restore). Without it the
    /// paywall is a sheet and simply dismisses.
    private let onUnlocked: (() -> Void)?
    
    /// - Parameter isRequired: blocks the app — no close button, can't be swiped away.
    init(isRequired: Bool = false, onUnlocked: (() -> Void)? = nil) {
        self.isRequired = isRequired
        self.onUnlocked = onUnlocked
        _viewModel = StateObject(wrappedValue: PaywallViewModel(isRequired: isRequired))
    }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            PaywallBackgroundView()
            
            ScrollView {
                VStack(spacing: 14) {
                    PaywallHeroView(
                        title: viewModel.viewState.headline,
                        subtitle: viewModel.viewState.subheadline
                    )
                    
                    PaywallStatusSectionView(
                        state: viewModel.viewState.status,
                        onManage: viewModel.manageSubscription
                    )
                    
                    if !viewModel.viewState.isPro {
                        PaywallPlansSectionView(
                            state: viewModel.viewState.plans,
                            selectedID: viewModel.viewState.selectedPlan?.id,
                            isPreview: viewModel.viewState.isPreview,
                            onSelect: viewModel.select,
                            onRetry: { Task { await viewModel.load() } }
                        )

                        if let plan = viewModel.viewState.selectedPlan, plan.trialEnds != nil {
                            PaywallTrialTimelineView(plan: plan)
                        }
                    }

                    // What's included comes after the choice, not before it.
                    PaywallFeaturesView(features: viewModel.viewState.features)
                        .padding(.top, 6)

                    // At accessibility sizes the terms and links scroll with the
                    // content instead of filling the sticky footer.
                    if typeSize.isAccessibilitySize {
                        if !viewModel.viewState.isPro {
                            PaywallFinePrint(plan: viewModel.viewState.selectedPlan)
                        }
                        PaywallLegalRow(isRestoring: viewModel.viewState.isRestoring,
                                        onRestore: viewModel.restore)
                    }

                    // A person to reach before and after paying (the top
                    // complaint about other apps: no support once you've paid).
                    SupportEmailLink(subject: SupportReport.billingSubject)
                }
                .padding(.horizontal, 20)
                .padding(.top, isRequired ? 16 : 28)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .safeAreaInset(edge: .bottom) {
                PaywallFooterView(
                    isPro: viewModel.viewState.isPro,
                    plan: viewModel.viewState.selectedPlan,
                    isPurchasing: viewModel.viewState.isPurchasing,
                    isRestoring: viewModel.viewState.isRestoring,
                    onPurchase: viewModel.purchaseSelected,
                    onRestore: viewModel.restore,
                    onDone: close,
                    showsDetails: !typeSize.isAccessibilitySize
                )
            }
            
            if !isRequired {
                PaywallCloseButton(action: close)
                    .padding(.trailing, 12)
                    .padding(.top, 4)
            }
        }
        .interactiveDismissDisabled(isRequired)
        .onChange(of: viewModel.viewState.unlocked) { _, unlocked in
            if unlocked { close() }
        }
        .task { await viewModel.load() }
        .alert(
            viewModel.viewState.message ?? "",
            isPresented: Binding(
                get: { viewModel.viewState.message != nil },
                set: { if !$0 {
                    DispatchQueue.main.async {
                        viewModel.viewState.message = nil
                    }
                  }
                }
            )
        ) {
            Button("OK", role: .cancel) {}
        }
        .preferredColorScheme(.light)
    }
    
    /// Leaves the paywall: back home after unlocking, or just closes the sheet.
    private func close() {
        if let onUnlocked { onUnlocked() } else { dismiss() }
    }
}

#Preview {
    PaywallView()
}
