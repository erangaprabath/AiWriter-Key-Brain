//
//  WelcomeView.swift
//  KeyBrainMac — Features/Welcome
//

import SwiftUI

struct WelcomeView: View {

    @StateObject private var viewModel = WelcomeViewModel()

    var body: some View {
        VStack(spacing: 0) {
            WelcomeHeader()
            VStack(spacing: 12) {
                WelcomePermissionStep(state: viewModel.viewState.permission,
                                      onAllow: viewModel.allowAccessibility)
                WelcomeKeyStep(state: viewModel.viewState.aiKey,
                               onSelectProvider: viewModel.selectProvider,
                               onSave: { key in Task { await viewModel.saveKey(key) } },
                               onDismissError: viewModel.dismissKeyError,
                               onOpenSettings: viewModel.openSettings)
                WelcomePracticeStep(state: viewModel.viewState.practice)
            }
            .padding(.horizontal, 28)
            WelcomeFooter(onDone: viewModel.finish)
        }
        .frame(width: 580)
        .background(WelcomeBackground())
        .tint(Theme.accent)
        .onAppear { viewModel.load() }
        .task { await viewModel.watchPermission() }
    }
}
