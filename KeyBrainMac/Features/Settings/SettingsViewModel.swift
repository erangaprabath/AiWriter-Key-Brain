//
//  SettingsViewModel.swift
//  KeyBrainMac — Features/Settings
//
//  Key Brain for Mac settings: Accessibility permission, the user's own
//  Gemini/ChatGPT key (saved in the Keychain) and model, the shortcuts, and
//  (debug builds) Test mode.
//

import AppKit
import Combine
import ServiceManagement

// MARK: - State Enums

enum AccessibilityState {
    case loading
    case data(Bool)
    case failure(Error)
}

struct AIKeyInfo {
    let provider: AIProvider
    let hasSavedKey: Bool
    let savedAt: Date?
    /// "AIza••••••••x9Qk": safe to show.
    let maskedKey: String?
}

enum AIKeyState {
    case loading
    case data(AIKeyInfo)
    case failure(Error)
}

struct ModelsInfo {
    let provider: AIProvider
    let models: [String]
    let selected: String
}

enum ModelsState {
    case loading
    case data(ModelsInfo)
    case failure(Error)
}

struct ShortcutsInfo {
    let shortcuts: [ShortcutAction: Shortcut]
    let recording: ShortcutAction?
    let refused: [ShortcutAction]
}

enum ShortcutsState {
    case loading
    case data(ShortcutsInfo)
    case failure(Error)
}

struct GeneralInfo {
    let typing: TypingLanguage?
    let testModeAvailable: Bool
    let testMode: Bool
}

enum GeneralState {
    case loading
    case data(GeneralInfo)
    case failure(Error)
}

struct AppearanceInfo {
    let style: ProgressStyle
    let opensAtLogin: Bool
    /// macOS wants the user to allow it in System Settings › General › Login Items.
    let loginNeedsApproval: Bool
}

enum AppearanceState {
    case loading
    case data(AppearanceInfo)
    case failure(Error)
}

// MARK: - ViewState

struct SettingsViewState {
    var accessibility: AccessibilityState = .loading
    var aiKey: AIKeyState = .loading
    var models: ModelsState = .loading
    var shortcuts: ShortcutsState = .loading
    var general: GeneralState = .loading
    var appearance: AppearanceState = .loading
}

// MARK: - ViewModel

@MainActor
final class SettingsViewModel: ObservableObject {

    @Published var viewState = SettingsViewState()

    private let setup: OwnKeySetup
    private var settings: AppSettingsStore { setup.settings }
    private var recordingMonitor: Any?
    private var refusedShortcuts: [ShortcutAction] = []

    init(setup: OwnKeySetup? = nil) {
        self.setup = setup ?? OwnKeySetup()
    }

    private var provider: AIProvider { setup.provider }

    // MARK: - Load

    func load() {
        // On the Mac, AI always runs on the user's own key.
        if settings.aiEngine.provider == nil { setup.provider = .gemini }
        refreshAccessibility()
        loadKey()
        loadModels()
        loadShortcuts()
        loadGeneral()
        loadAppearance()
    }

    private func loadAppearance() {
        let status = SMAppService.mainApp.status
        viewState.appearance = .data(AppearanceInfo(style: ProgressStyle.current,
                                                    opensAtLogin: status == .enabled,
                                                    loginNeedsApproval: status == .requiresApproval))
    }

    /// Polls while Settings is open: the permission is turned on in System Settings.
    func watchAccessibility() async {
        while !Task.isCancelled {
            refreshAccessibility()
            try? await Task.sleep(for: .seconds(1.5))
        }
    }

    func refreshAccessibility() {
        viewState.accessibility = .data(AccessibilityPermission.isGranted)
    }

    private func loadKey() {
        do {
            let saved = try setup.savedKey()
            viewState.aiKey = .data(AIKeyInfo(provider: provider, hasSavedKey: saved != nil,
                                              savedAt: saved?.savedAt, maskedKey: saved?.masked))
        } catch {
            viewState.aiKey = .failure(error)
        }
    }

    private func loadModels() {
        let usable = OwnKeyRouting.usableModels(for: provider, settings: settings)
        let models = usable.isEmpty ? OwnKeyRouting.preferredModels(for: provider) : usable
        let selected = OwnKeyRouting.model(for: provider, settings: settings)
        viewState.models = .data(ModelsInfo(provider: provider,
                                            models: models.contains(selected) ? models : [selected] + models,
                                            selected: selected))
    }

    private func loadShortcuts(recording: ShortcutAction? = nil) {
        let shortcuts = Dictionary(uniqueKeysWithValues: ShortcutAction.allCases.map { ($0, ShortcutStore.shortcut(for: $0)) })
        viewState.shortcuts = .data(ShortcutsInfo(shortcuts: shortcuts, recording: recording, refused: refusedShortcuts))
    }

    private func loadGeneral() {
        #if DEBUG
        let available = true
        #else
        let available = false
        #endif
        viewState.general = .data(GeneralInfo(typing: settings.userProfile.typing,
                                              testModeAvailable: available,
                                              testMode: MacRefineEngine.isTestMode))
    }

    // MARK: - Accessibility

    func openAccessibilitySettings() {
        AccessibilityPermission.request()
        AccessibilityPermission.openSystemSettings()
    }

    // MARK: - AI key

    func selectProvider(_ provider: AIProvider) {
        setup.provider = provider
        loadKey()
        loadModels()
    }

    /// Checks the key with the provider (lists its models), then saves it.
    func saveKey(_ key: String) async {
        viewState.aiKey = .loading
        do {
            try await setup.save(key)
            loadKey()
            loadModels()
        } catch {
            viewState.aiKey = .failure(error)
        }
    }

    func removeKey() {
        do {
            try setup.remove()
            loadKey()
            loadModels()
        } catch {
            viewState.aiKey = .failure(error)
        }
    }

    /// Back from an error to the key form.
    func dismissKeyError() {
        loadKey()
    }

    // MARK: - Model

    func selectModel(_ model: String) {
        settings.setOwnKeyModel(model, for: provider)
        loadModels()
    }

    // MARK: - Shortcuts

    func startRecording(_ action: ShortcutAction) {
        stopRecording()
        // Pressing the current shortcut must reach this window, not run it.
        HotKeyCenter.shared.unregisterAll()
        loadShortcuts(recording: action)
        recordingMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            if event.keyCode == 53 { // Esc
                self.finishRecording(nil, for: action)
            } else if let shortcut = Shortcut(event: event) {
                self.finishRecording(shortcut, for: action)
            }
            return nil
        }
    }

    func resetShortcuts() {
        stopRecording()
        ShortcutAction.allCases.forEach { ShortcutStore.save($0.defaultShortcut, for: $0) }
        refusedShortcuts = AppCoordinator.shared.registerShortcuts()
        loadShortcuts()
    }

    private func finishRecording(_ shortcut: Shortcut?, for action: ShortcutAction) {
        stopRecording()
        if let shortcut { ShortcutStore.save(shortcut, for: action) }
        refusedShortcuts = AppCoordinator.shared.registerShortcuts()
        loadShortcuts()
    }

    private func stopRecording() {
        if let recordingMonitor { NSEvent.removeMonitor(recordingMonitor) }
        recordingMonitor = nil
    }

    // MARK: - General

    func selectTyping(_ typing: TypingLanguage?) {
        var profile = settings.userProfile
        profile.typing = typing
        settings.userProfile = profile
        loadGeneral()
    }

    func setTestMode(_ on: Bool) {
        UserDefaults.standard.set(on, forKey: MacRefineEngine.testModeKey)
        loadGeneral()
    }

    // MARK: - Appearance

    func selectProgressStyle(_ style: ProgressStyle) {
        ProgressStyle.current = style
        loadAppearance()
        ConversionHUDController.shared.preview()
    }

    func previewProgress() {
        ConversionHUDController.shared.preview()
    }

    func setOpensAtLogin(_ on: Bool) {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            loadAppearance()
        } catch {
            viewState.appearance = .failure(error)
        }
    }

    func dismissAppearanceError() {
        loadAppearance()
    }
}
