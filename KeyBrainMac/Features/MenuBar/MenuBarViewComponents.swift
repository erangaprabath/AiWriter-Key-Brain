//
//  MenuBarViewComponents.swift
//  KeyBrainMac — Features/MenuBar
//

import SwiftUI

struct MenuBarActions {
    let run: (RefineMode) -> Void
    let undo: () -> Void
    let openSettings: () -> Void
    let openWelcome: () -> Void
    let openAccessibility: () -> Void
    let quit: () -> Void
}

// MARK: - Menu bar icon

struct MenuBarLabel: View {
    let state: MenuStatusState

    var body: some View {
        switch state {
        case .loading:
            Image(systemName: "ellipsis.bubble.fill")
        case .data:
            Image(systemName: "character.bubble")
        case .failure:
            Image(systemName: "exclamationmark.bubble")
        }
    }
}

// MARK: - Status Section

struct MenuBarStatusView: View {
    let state: MenuStatusState

    var body: some View {
        switch state {
        case .loading:
            MenuBarStatusLoadingView()
        case .data(let status):
            MenuBarStatusDataView(status: status)
        case .failure(let error):
            MenuBarStatusFailureView(error: error)
        }
    }
}

private struct MenuBarStatusLoadingView: View {
    var body: some View {
        Text("Key Brain — working…")
    }
}

private struct MenuBarStatusDataView: View {
    let status: MenuStatus
    var body: some View {
        Text("Key Brain — \(status.message)")
    }
}

private struct MenuBarStatusFailureView: View {
    let error: Error
    var body: some View {
        Text("⚠︎ \(error.localizedDescription)")
    }
}

// MARK: - Info Section (tools, Undo, Settings)

struct MenuBarInfoView: View {
    let state: MenuInfoState
    let actions: MenuBarActions

    var body: some View {
        switch state {
        case .loading:
            MenuBarInfoLoadingView(actions: actions)
        case .data(let info):
            MenuBarInfoDataView(info: info, actions: actions)
        case .failure(let error):
            MenuBarInfoFailureView(error: error, actions: actions)
        }
    }
}

private struct MenuBarInfoLoadingView: View {
    let actions: MenuBarActions
    var body: some View {
        Divider()
        Button("Quit Key Brain", action: actions.quit)
    }
}

private struct MenuBarInfoDataView: View {
    let info: MenuInfo
    let actions: MenuBarActions

    var body: some View {
        if !info.accessibilityGranted {
            Button {
                actions.openAccessibility()
            } label: {
                Label("Allow Accessibility access…", systemImage: "exclamationmark.triangle")
            }
        }
        if !info.isReady {
            Button {
                actions.openSettings()
            } label: {
                Label("Add your Gemini or ChatGPT key…", systemImage: "key")
            }
        }
        if info.isTestMode {
            Text("Test mode: tools only UPPERCASE (no AI)")
        }
        Divider()
        Section("Convert the text you're typing") {
            ForEach(info.tools, id: \.self) { mode in
                Button {
                    actions.run(mode)
                } label: {
                    Label(mode == .transliterate ? "\(mode.title)    \(info.toEnglishShortcut)" : mode.title,
                          systemImage: MacRefineEngine.symbol(for: mode))
                }
            }
        }
        Text("\(info.toolPickerShortcut) opens these at your cursor")
        Divider()
        Button {
            actions.undo()
        } label: {
            Label("Undo Last Change", systemImage: "arrow.uturn.backward")
        }
        .disabled(!info.canUndo)
        Divider()
        Button("Welcome & Setup…", action: actions.openWelcome)
        Button("Settings…", action: actions.openSettings)
            .keyboardShortcut(",")
        Button("Quit Key Brain", action: actions.quit)
            .keyboardShortcut("q")
    }
}

private struct MenuBarInfoFailureView: View {
    let error: Error
    let actions: MenuBarActions
    var body: some View {
        Text(error.localizedDescription)
        Divider()
        Button("Settings…", action: actions.openSettings)
        Button("Quit Key Brain", action: actions.quit)
    }
}
