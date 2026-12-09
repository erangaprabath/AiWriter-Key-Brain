//
//  MenuBarViewModel.swift
//  KeyBrainMac — Features/MenuBar
//
//  The menu-bar menu: status, the AI tools, Undo, Settings, Quit.
//

import AppKit
import Combine

// MARK: - State Enums

/// What Key Brain is doing now. `loading` = converting.
enum MenuStatusState {
    case loading
    case data(MenuStatus)
    case failure(Error)
}

struct MenuStatus {
    let message: String
}

enum MenuInfoState {
    case loading
    case data(MenuInfo)
    case failure(Error)
}

struct MenuInfo {
    let accessibilityGranted: Bool
    let canUndo: Bool
    let tools: [RefineMode]
    let toEnglishShortcut: String
    let toolPickerShortcut: String
    let isTestMode: Bool
    /// An AI key is saved (or Test mode is on).
    let isReady: Bool
}

// MARK: - ViewState

struct MenuBarViewState {
    var status: MenuStatusState = .data(MenuStatus(message: "Ready"))
    var info: MenuInfoState = .loading
}

// MARK: - ViewModel

@MainActor
final class MenuBarViewModel: ObservableObject {

    @Published var viewState = MenuBarViewState()

    private let converter: TextConverter
    private var subscriptions = Set<AnyCancellable>()

    init(converter: TextConverter? = nil) {
        let converter = converter ?? .shared
        self.converter = converter
        converter.phase
            .receive(on: RunLoop.main)
            .sink { [weak self] phase in self?.apply(phase) }
            .store(in: &subscriptions)
        // Accessibility can be turned on in System Settings at any time.
        Timer.publish(every: 2, on: .main, in: .common).autoconnect()
            .sink { [weak self] _ in self?.refreshInfo() }
            .store(in: &subscriptions)
        refreshInfo()
    }

    func refreshInfo() {
        viewState.info = .data(MenuInfo(
            accessibilityGranted: AccessibilityPermission.isGranted,
            canUndo: converter.canUndo,
            tools: MacRefineEngine.tools,
            toEnglishShortcut: ShortcutStore.shortcut(for: .toEnglish).displayString,
            toolPickerShortcut: ShortcutStore.shortcut(for: .toolPicker).displayString,
            isTestMode: MacRefineEngine.isTestMode,
            isReady: MacRefineEngine.isReady
        ))
    }

    private func apply(_ phase: ConversionPhase) {
        switch phase {
        case .idle: viewState.status = .data(MenuStatus(message: "Ready"))
        case .working: viewState.status = .loading
        case .done: viewState.status = .data(MenuStatus(message: "Done"))
        case .undone: viewState.status = .data(MenuStatus(message: "Original text restored"))
        case .failed(let error): viewState.status = .failure(error)
        }
        refreshInfo()
    }

    // MARK: - Actions

    func run(_ mode: RefineMode) {
        // The menu is still closing; let the user's app get its focus back first.
        Task {
            try? await Task.sleep(for: .milliseconds(150))
            converter.run(mode)
        }
    }

    func undo() { converter.undo() }

    func openSettings() { AppCoordinator.shared.showSettings() }

    func openWelcome() { AppCoordinator.shared.showWelcome() }

    func openAccessibilitySettings() {
        AccessibilityPermission.request()
        AccessibilityPermission.openSystemSettings()
    }

    func quit() { NSApp.terminate(nil) }
}
