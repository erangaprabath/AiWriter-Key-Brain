//
//  Shortcut.swift
//  KeyBrainMac — Services
//
//  A global keyboard shortcut (key + modifiers) and where it is saved.
//

import AppKit
import Carbon.HIToolbox

/// What a global shortcut does.
enum ShortcutAction: String, CaseIterable, Identifiable {
    /// Runs To English on the focused field.
    case toEnglish
    /// Opens the tool picker at the cursor.
    case toolPicker

    var id: String { rawValue }

    var title: String {
        switch self {
        case .toEnglish: return "To English"
        case .toolPicker: return "Pick a tool"
        }
    }

    /// The number Carbon sends back when the shortcut is pressed.
    var hotKeyID: UInt32 {
        switch self {
        case .toEnglish: return 1
        case .toolPicker: return 2
        }
    }

    var defaultShortcut: Shortcut {
        switch self {
        case .toEnglish:
            return Shortcut(keyCode: UInt32(kVK_Space), carbonModifiers: UInt32(controlKey), keyLabel: "Space")
        case .toolPicker:
            return Shortcut(keyCode: UInt32(kVK_Space), carbonModifiers: UInt32(controlKey | optionKey), keyLabel: "Space")
        }
    }
}

nonisolated struct Shortcut: Codable, Equatable, Sendable {
    var keyCode: UInt32
    /// Carbon modifier flags (controlKey, optionKey, cmdKey, shiftKey).
    var carbonModifiers: UInt32
    /// What the key is called, saved when it was recorded ("Space", "E").
    var keyLabel: String

    /// "⌃⌥Space"
    var displayString: String {
        var text = ""
        if carbonModifiers & UInt32(controlKey) != 0 { text += "⌃" }
        if carbonModifiers & UInt32(optionKey) != 0 { text += "⌥" }
        if carbonModifiers & UInt32(shiftKey) != 0 { text += "⇧" }
        if carbonModifiers & UInt32(cmdKey) != 0 { text += "⌘" }
        return text + keyLabel
    }
}

extension Shortcut {

    /// A shortcut from a key press while recording. Needs ⌃, ⌥ or ⌘, so plain
    /// typing is never taken over.
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        var modifiers: UInt32 = 0
        if flags.contains(.control) { modifiers |= UInt32(controlKey) }
        if flags.contains(.option) { modifiers |= UInt32(optionKey) }
        if flags.contains(.shift) { modifiers |= UInt32(shiftKey) }
        if flags.contains(.command) { modifiers |= UInt32(cmdKey) }
        guard modifiers & UInt32(controlKey | optionKey | cmdKey) != 0 else { return nil }
        self.init(keyCode: UInt32(event.keyCode), carbonModifiers: modifiers,
                  keyLabel: Self.label(for: event))
    }

    private static func label(for event: NSEvent) -> String {
        switch Int(event.keyCode) {
        case kVK_Space: return "Space"
        case kVK_Return: return "↩"
        case kVK_Tab: return "⇥"
        case kVK_Delete: return "⌫"
        case kVK_LeftArrow: return "←"
        case kVK_RightArrow: return "→"
        case kVK_UpArrow: return "↑"
        case kVK_DownArrow: return "↓"
        case kVK_F1...kVK_F20: return "F\(functionKeyNumber(event.keyCode))"
        default:
            let characters = event.charactersIgnoringModifiers?.uppercased() ?? ""
            return characters.isEmpty ? "Key \(event.keyCode)" : characters
        }
    }

    private static func functionKeyNumber(_ keyCode: UInt16) -> Int {
        let codes = [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
                     kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20]
        return (codes.firstIndex(of: Int(keyCode)) ?? 0) + 1
    }
}

/// Saves the shortcuts in the Mac app's defaults.
enum ShortcutStore {

    private static func key(_ action: ShortcutAction) -> String { "mac.shortcut.\(action.rawValue)" }

    static func shortcut(for action: ShortcutAction) -> Shortcut {
        guard let data = UserDefaults.standard.data(forKey: key(action)),
              let shortcut = try? JSONDecoder().decode(Shortcut.self, from: data) else {
            return action.defaultShortcut
        }
        return shortcut
    }

    static func save(_ shortcut: Shortcut, for action: ShortcutAction) {
        UserDefaults.standard.set(try? JSONEncoder().encode(shortcut), forKey: key(action))
    }
}
