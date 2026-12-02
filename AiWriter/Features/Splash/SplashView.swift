//
//  SplashView.swift
//  AiWriter — Features/Splash
//

import SwiftUI

struct SplashView: View {

    @StateObject private var viewModel = SplashViewModel()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let onFinish: (SplashLaunch) -> Void

    var body: some View {
        ZStack {
            SplashBackgroundView()

            VStack(spacing: 28) {
                Spacer()
                SplashLogoView(
                    revealedKeys: viewModel.viewState.revealedKeys,
                    aiLit: viewModel.viewState.aiLit
                )
                SplashTaglineView(isShown: viewModel.viewState.showTagline)
                Spacer()
                SplashLaunchStatusView(state: viewModel.viewState.launch)
                    .padding(.bottom, 24)
            }
            .padding(.horizontal, 24)
        }
        .task {
            let launch = await viewModel.start(reduceMotion: reduceMotion)
            onFinish(launch)
        }
    }
}

#Preview {
    SplashView { _ in }
}
