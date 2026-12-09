//
//  MenuBarView.swift
//  KeyBrainMac — Features/MenuBar
//

import SwiftUI

struct MenuBarView: View {

    @ObservedObject var viewModel: MenuBarViewModel

    var body: some View {
        MenuBarStatusView(state: viewModel.viewState.status)
        MenuBarInfoView(state: viewModel.viewState.info, actions: MenuBarActions(
            run: viewModel.run,
            undo: viewModel.undo,
            openSettings: viewModel.openSettings,
            openWelcome: viewModel.openWelcome,
            openAccessibility: viewModel.openAccessibilitySettings,
            quit: viewModel.quit
        ))
    }
}
