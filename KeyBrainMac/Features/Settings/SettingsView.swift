//
//  SettingsView.swift
//  KeyBrainMac — Features/Settings
//
//  A System Settings–style window: a sidebar of panes (General, AI,
//  Shortcuts, Appearance, About) and the chosen pane on the right.
//

import SwiftUI

struct SettingsView: View {

    @StateObject private var viewModel = SettingsViewModel()
    @State private var pane: SettingsPane = .general

    var body: some View {
        NavigationSplitView {
            SettingsSidebar(selection: $pane)
                .navigationSplitViewColumnWidth(200)
        } detail: {
            SettingsPaneView(pane: pane, state: viewModel.viewState, actions: actions)
        }
        .frame(width: 800, height: 580)
        .tint(Theme.accent)
        .onAppear { viewModel.load() }
        .task { await viewModel.watchAccessibility() }
    }

    private var actions: SettingsActions {
        SettingsActions(
            openAccessibility: viewModel.openAccessibilitySettings,
            selectProvider: viewModel.selectProvider,
            saveKey: { key in Task { await viewModel.saveKey(key) } },
            removeKey: viewModel.removeKey,
            dismissKeyError: viewModel.dismissKeyError,
            selectModel: viewModel.selectModel,
            recordShortcut: viewModel.startRecording,
            resetShortcuts: viewModel.resetShortcuts,
            selectTyping: viewModel.selectTyping,
            setTestMode: viewModel.setTestMode,
            selectProgressStyle: viewModel.selectProgressStyle,
            previewProgress: viewModel.previewProgress,
            setOpensAtLogin: viewModel.setOpensAtLogin,
            dismissAppearanceError: viewModel.dismissAppearanceError
        )
    }
}
