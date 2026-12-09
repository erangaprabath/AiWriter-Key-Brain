//
//  PasteboardFallback.swift
//  KeyBrainMac — Services
//
//  For fields Accessibility can't change (browsers, Electron apps such as
//  Slack and WhatsApp Desktop): copy the text with ⌘C (⌘A first when nothing
//  is selected), paste the result with ⌘V, then put the user's own clipboard
//  back. Sending key presses needs the same Accessibility permission.
//

import AppKit
import Carbon.HIToolbox

/// Everything on the clipboard, so it can be put back afterwards.
struct PasteboardSnapshot {

    private let items: [[NSPasteboard.PasteboardType: Data]]

    static func take(_ pasteboard: NSPasteboard = .general) -> PasteboardSnapshot {
        let items = (pasteboard.pasteboardItems ?? []).map { item in
            Dictionary(uniqueKeysWithValues: item.types.compactMap { type in item.data(forType: type).map { (type, $0) } })
        }
        return PasteboardSnapshot(items: items)
    }

    func restore(to pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        guard !items.isEmpty else { return }
        let restored = items.map { item -> NSPasteboardItem in
            let pasteboardItem = NSPasteboardItem()
            for (type, data) in item { pasteboardItem.setData(data, forType: type) }
            return pasteboardItem
        }
        pasteboard.writeObjects(restored)
    }
}

enum PasteboardFallback {

    /// Tells clipboard managers not to keep Key Brain's temporary copies.
    private static let transientType = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    /// Copies the selection, or (when nothing is selected) the whole field.
    /// Returns the text and whether ⌘A was used.
    static func copyText() async -> (text: String, selectedAll: Bool)? {
        await KeySender.waitForModifiersReleased()
        if let selection = await copy(), !selection.isEmpty { return (selection, false) }
        KeySender.press(kVK_ANSI_A, flags: .maskCommand)
        try? await Task.sleep(for: .milliseconds(80))
        guard let all = await copy(), !all.isEmpty else { return nil }
        return (all, true)
    }

    /// Pastes `text` over the current selection.
    static func paste(_ text: String) async {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        let item = NSPasteboardItem()
        item.setString(text, forType: .string)
        item.setData(Data(), forType: transientType)
        pasteboard.writeObjects([item])
        await KeySender.waitForModifiersReleased()
        KeySender.press(kVK_ANSI_V, flags: .maskCommand)
        // Apps read the clipboard a moment after ⌘V; wait before restoring it.
        try? await Task.sleep(for: .milliseconds(450))
    }

    /// ⌘C, then waits for the clipboard to change. nil when nothing was copied.
    private static func copy() async -> String? {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        let before = pasteboard.changeCount
        KeySender.press(kVK_ANSI_C, flags: .maskCommand)
        for _ in 0..<12 {
            try? await Task.sleep(for: .milliseconds(30))
            if pasteboard.changeCount != before { break }
        }
        guard pasteboard.changeCount != before else { return nil }
        return pasteboard.string(forType: .string)
    }
}

enum KeySender {

    static func press(_ keyCode: Int, flags: CGEventFlags = []) {
        let source = CGEventSource(stateID: .hidSystemState)
        let key = CGKeyCode(keyCode)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false) else { return }
        down.flags = flags
        up.flags = flags
        down.post(tap: .cghidEventTap)
        up.post(tap: .cghidEventTap)
    }

    /// The shortcut's own keys (⌃, ⌥…) may still be held; a ⌘C sent while ⌃
    /// is down arrives as ⌃⌘C. Waits up to a second for them to be let go.
    static func waitForModifiersReleased() async {
        let held: CGEventFlags = [.maskControl, .maskAlternate, .maskShift, .maskCommand]
        for _ in 0..<50 {
            if CGEventSource.flagsState(.combinedSessionState).intersection(held).isEmpty { return }
            try? await Task.sleep(for: .milliseconds(20))
        }
    }
}
