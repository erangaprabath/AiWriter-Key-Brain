//
//  WelcomeViewModel.swift
//  KeyBrainMac — Features/Welcome
//
//  First run: three steps with live checkmarks.
//  1. Allow Accessibility (so Key Brain can read and replace text).
//  2. Add a Gemini or ChatGPT key.
//  3. Try it in a practice box: press ⌃Space and watch it turn into English.
//

import AppKit
import Combine

// MARK: - State Enums

enum WelcomePermissionState {
    case loading
    case data(Bool)
    case failure(Error)
}

struct WelcomeKeyInfo {
    let provider: AIProvider
    let hasKey: Bool
    let isTestMode: Bool

    var isDone: Bool { hasKey || isTestMode }
}

enum WelcomeKeyState {
    case loading
    case data(WelcomeKeyInfo)
    case failure(Error)
}

struct WelcomePractice {
    let shortcut: Shortcut
    let sample: String
    /// The practice text was converted at least once.
    let converted: Bool
    /// Steps 1 and 2 are done, so the shortcut will work.
    let ready: Bool
}

enum WelcomePracticeState {
    case loading
    case data(WelcomePractice)
    case failure(Error)
}

// MARK: - ViewState

struct WelcomeViewState {
    var permission: WelcomePermissionState = .loading
    var aiKey: WelcomeKeyState = .loading
    var practice: WelcomePracticeState = .loading
}

// MARK: - ViewModel

@MainActor
final class WelcomeViewModel: ObservableObject {

    @Published var viewState = WelcomeViewState()

    static let sample = "sorry machan mata heta enna bae, poddak wada wadi"

    private let setup = OwnKeySetup()
    private var converted = false
    private var subscription: AnyCancellable?

    init() {
        // A conversion done while this window is in front is the practice one.
        subscription = TextConverter.shared.phase
            .receive(on: RunLoop.main)
            .sink { [weak self] phase in
                guard case .done = phase, NSApp.isActive else { return }
                self?.converted = true
                self?.loadPractice()
            }
    }

    func load() {
        loadPermission()
        loadKey()
        loadPractice()
    }

    /// The permission is granted in System Settings: check every second.
    func watchPermission() async {
        while !Task.isCancelled {
            let granted = AccessibilityPermission.isGranted
            if case .data(granted) = viewState.permission {} else {
                viewState.permission = .data(granted)
                loadPractice()
            }
            try? await Task.sleep(for: .seconds(1))
        }
    }

    private func loadPermission() {
        viewState.permission = .data(AccessibilityPermission.isGranted)
    }

    private func loadKey() {
        viewState.aiKey = .data(WelcomeKeyInfo(provider: setup.provider, hasKey: setup.hasKey,
                                               isTestMode: MacRefineEngine.isTestMode))
    }

    private func loadPractice() {
        viewState.practice = .data(WelcomePractice(shortcut: ShortcutStore.shortcut(for: .toEnglish),
                                                   sample: Self.sample,
                                                   converted: converted,
                                                   ready: AccessibilityPermission.isGranted && MacRefineEngine.isReady))
    }

    // MARK: - Actions

    func allowAccessibility() {
        AccessibilityPermission.request()
        AccessibilityPermission.openSystemSettings()
    }

    func selectProvider(_ provider: AIProvider) {
        setup.provider = provider
        loadKey()
    }

    func saveKey(_ key: String) async {
        viewState.aiKey = .loading
        do {
            try await setup.save(key)
            loadKey()
            loadPractice()
        } catch {
            viewState.aiKey = .failure(error)
        }
    }

    func dismissKeyError() {
        loadKey()
    }

    func openSettings() {
        AppCoordinator.shared.showSettings()
    }

    func finish() {
        AppCoordinator.shared.closeWelcome()
    }
}
