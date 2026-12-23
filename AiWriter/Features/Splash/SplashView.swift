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
            SplashBackgroundView(isShown: viewModel.viewState.key != .hidden)
            // Behind the key, so they come out from under it.
            SplashToolsView(tools: SplashTool.all, start: viewModel.viewState.toolsStart)
            SplashKeyView(key: viewModel.viewState.key, onDrawn: viewModel.keyDrawn)
            SplashTitleView(title: viewModel.viewState.title)
            SplashLaunchStatusView(state: viewModel.viewState.launch)
                .opacity(viewModel.viewState.showsStatus ? 1 : 0)
                .frame(maxHeight: .infinity, alignment: .bottom)
                .padding(.bottom, 24)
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
