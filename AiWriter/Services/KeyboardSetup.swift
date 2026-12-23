//
//  KeyboardSetup.swift
//  AiWriter — Services
//
//  One place that answers "is the KIVO keyboard set up?" — used by the
//  setup guide, the dashboard banner and Settings.
//

import UIKit

enum KeyboardSetup {

    /// Bundle id of the keyboard extension (app id + ".AiWriterKeyboard").
    private static var keyboardBundleID: String {
        (Bundle.main.bundleIdentifier ?? "") + ".AiWriterKeyboard"
    }

    static func currentStatus() -> KeyboardSetupStatus {
        #if DEBUG
        // App Store screenshots show the finished setup.
        if ProcessInfo.processInfo.environment["KB_CAPTURE"] != nil {
            return KeyboardSetupStatus(isAdded: true, hasFullAccess: true)
        }
        // Design checks: KB_KEYBOARD_SETUP=none, added or full.
        if let setup = ProcessInfo.processInfo.environment["KB_KEYBOARD_SETUP"] {
            return KeyboardSetupStatus(isAdded: setup != "none", hasFullAccess: setup == "full")
        }
        #endif
        return KeyboardSetupStatus(
            isAdded: isKeyboardAdded(),
            hasFullAccess: AppSettingsStore.shared.keyboardHasFullAccess
        )
    }

    /// Opens KIVO's page in the Settings app (where the Keyboards row lives).
    @MainActor
    static func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }

    private static func isKeyboardAdded() -> Bool {
        let keyboards = UserDefaults.standard.object(forKey: "AppleKeyboards") as? [String] ?? []
        return keyboards.contains(keyboardBundleID)
    }
}
