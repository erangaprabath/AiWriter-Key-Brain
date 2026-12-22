//
//  PaymentRemindersView.swift
//  AiWriter — Features/PaymentReminders
//

import SwiftUI

struct PaymentRemindersView: View {

    @StateObject private var viewModel = PaymentRemindersViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ScrollView {
            PaymentRemindersSectionView(
                state: viewModel.viewState.reminders,
                actions: PaymentRemindersActions(
                    onSetOn: viewModel.setOn,
                    onTrialDays: viewModel.setTrialDays,
                    onMonthly: viewModel.toggleMonthly,
                    onYearly: viewModel.toggleYearly,
                    onTime: viewModel.setTime,
                    onAllow: viewModel.allowNotifications,
                    onOpenSettings: viewModel.openSystemSettings,
                    onRetry: { Task { await viewModel.load() } }
                )
            )
            .padding(20)
        }
        .background(Theme.canvas.ignoresSafeArea())
        .navigationTitle(String(localized: "Payment reminders", comment: "Screen title"))
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        // Back from iOS Settings: notifications may have been turned on.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await viewModel.load() } }
        }
    }
}

#Preview {
    NavigationStack { PaymentRemindersView() }
}
