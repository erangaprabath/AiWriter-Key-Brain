//
//  AppCoordinator.swift
//  KeyBrainMac — App
//
//  Starts Key Brain for Mac: the global shortcuts, the bubble, the config
//  download, and the Settings window.
//

import AppKit
import SwiftUI

final class AppCoordinator {

    static let shared = AppCoordinator()

    private var settingsWindow: NSWindow?
    private var welcomeWindow: NSWindow?

    func start() {
        RemoteConfigStore.shared.refreshIfStale()
        ConversionHUDController.shared.start()
        registerShortcuts()
        DebugHooks.install()
        // First run, or not set up yet: show the three steps.
        DebugLog.log("start: accessibility=\(AccessibilityPermission.isGranted) ready=\(MacRefineEngine.isReady) testMode=\(MacRefineEngine.isTestMode) key=\(OwnKeySetup().hasKey)")
        if !AccessibilityPermission.isGranted || !MacRefineEngine.isReady { showWelcome() }
    }

    /// Registers both shortcuts. Returns the ones macOS refused.
    @discardableResult
    func registerShortcuts() -> [ShortcutAction] {
        ShortcutAction.allCases.filter { action in
            !HotKeyCenter.shared.register(ShortcutStore.shortcut(for: action), for: action) { [weak self] in
                self?.perform(action)
            }
        }
    }

    func perform(_ action: ShortcutAction) {
        switch action {
        case .toEnglish:
            TextConverter.shared.run(.transliterate)
        case .toolPicker:
            showToolPicker()
        }
    }

    /// Reads the focused field first, then opens the picker at the caret.
    func showToolPicker() {
        guard !ToolPickerController.shared.isOpen else { return ToolPickerController.shared.close() }
        let target = FocusedText.captureTarget()
        ToolPickerController.shared.show(at: target?.anchor ?? NSEvent.mouseLocation) { mode in
            TextConverter.shared.run(mode, target: target)
        }
    }

    func showSettings() {
        if settingsWindow == nil {
            settingsWindow = makeWindow(title: "Key Brain Settings", content: SettingsView())
        }
        present(settingsWindow)
    }

    func showWelcome() {
        if welcomeWindow == nil {
            welcomeWindow = makeWindow(title: "Welcome to Key Brain", content: WelcomeView(), hidesTitle: true)
        }
        present(welcomeWindow)
    }

    #if DEBUG
    func debugWelcomeWindow() -> NSWindow { showWelcome(); return welcomeWindow! }
    func debugSettingsWindow() -> NSWindow { showSettings(); return settingsWindow! }
    #endif

    func closeWelcome() {
        welcomeWindow?.close()
    }

    private func present(_ window: NSWindow?) {
        NSApp.activate(ignoringOtherApps: true)
        window?.makeKeyAndOrderFront(nil)
    }

    private func makeWindow<Content: View>(title: String, content: Content, hidesTitle: Bool = false) -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = title
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = hidesTitle
        window.titleVisibility = hidesTitle ? .hidden : .visible
        window.isMovableByWindowBackground = hidesTitle
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }
}
