//
//  FocusedText.swift
//  KeyBrainMac — Services
//
//  Reads and replaces the text in the focused field of another app through
//  the Accessibility API (AXUIElement). Works in native apps (Notes,
//  TextEdit, Mail, Messages…). Browsers and Electron apps use the copy/paste
//  path instead (see PasteboardFallback), because setting a web field's value
//  through Accessibility can skip the page's own input handling.
//

import AppKit
import ApplicationServices
import Carbon.HIToolbox

enum AccessibilityPermission {

    static var isGranted: Bool { AXIsProcessTrusted() }

    /// Shows macOS's "Key Brain would like to control this computer" prompt
    /// (once per app build); the user turns it on in System Settings.
    static func request() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openSystemSettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }
}

/// The app and field the user was typing in when they pressed the shortcut.
struct TextTarget {
    let app: NSRunningApplication
    /// The focused element, when Accessibility exposes one.
    let element: AXUIElement?
    /// A password field: Key Brain never reads or changes it.
    let isSecure: Bool
    /// Browsers and Electron apps: use copy/paste, not Accessibility writes.
    let prefersPaste: Bool
    /// Where to show the "working…" bubble (Cocoa screen coordinates).
    let anchor: NSPoint
}

/// What Accessibility could read from the focused field.
struct FieldSnapshot {
    let value: String
    let selectedText: String
    let selectedRange: CFRange?

    var hasSelection: Bool { !selectedText.isEmpty }
}

enum FocusedText {

    // MARK: - Target

    /// The focused field of the frontmost app, read before anything else
    /// happens (a panel opening could move the focus).
    static func captureTarget() -> TextTarget? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let appElement = AXUIElementCreateApplication(app.processIdentifier)
        AXUIElementSetMessagingTimeout(appElement, 0.6)
        // Electron apps build their accessibility tree only when asked.
        AXUIElementSetAttributeValue(appElement, "AXManualAccessibility" as CFString, kCFBooleanTrue)

        let element: AXUIElement? = copy(appElement, kAXFocusedUIElementAttribute)
        let secure = element.map { isSecureField($0) } ?? false
        return TextTarget(app: app,
                          element: element,
                          isSecure: secure || (element == nil && IsSecureEventInputEnabled()),
                          prefersPaste: isWebOrElectron(app),
                          anchor: element.flatMap { caretPoint($0) } ?? NSEvent.mouseLocation)
    }

    // MARK: - Read

    /// The field's text and selection, or nil when Accessibility can't read it.
    static func snapshot(of element: AXUIElement) -> FieldSnapshot? {
        let value: String? = copy(element, kAXValueAttribute)
        let selected: String? = copy(element, kAXSelectedTextAttribute)
        guard value != nil || selected != nil else { return nil }
        return FieldSnapshot(value: value ?? "", selectedText: selected ?? "",
                             selectedRange: selectedRange(of: element))
    }

    // MARK: - Write

    /// Replaces the selected text. True when the field really changed.
    static func replaceSelection(in element: AXUIElement, with text: String, before: FieldSnapshot) -> Bool {
        guard AXUIElementSetAttributeValue(element, kAXSelectedTextAttribute as CFString, text as CFString) == .success
        else { return false }
        return currentValue(of: element).map { $0 != before.value } ?? false
    }

    /// Replaces the whole field. True when the field really changed.
    static func replaceValue(in element: AXUIElement, with text: String, before: String) -> Bool {
        guard AXUIElementSetAttributeValue(element, kAXValueAttribute as CFString, text as CFString) == .success
        else { return false }
        guard let now = currentValue(of: element) else { return false }
        return now != before || now == text
    }

    /// Puts the original text and selection back (Undo).
    static func restore(_ snapshot: FieldSnapshot, in element: AXUIElement) -> Bool {
        guard AXUIElementSetAttributeValue(element, kAXValueAttribute as CFString, snapshot.value as CFString) == .success,
              currentValue(of: element) == snapshot.value else { return false }
        if var range = snapshot.selectedRange, let value = AXValueCreate(.cfRange, &range) {
            AXUIElementSetAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, value)
        }
        return true
    }

    static func currentValue(of element: AXUIElement) -> String? {
        copy(element, kAXValueAttribute)
    }

    // MARK: - Helpers

    private static func copy<T>(_ element: AXUIElement, _ attribute: String) -> T? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? T
    }

    private static func isSecureField(_ element: AXUIElement) -> Bool {
        let subrole: String? = copy(element, kAXSubroleAttribute)
        let role: String? = copy(element, kAXRoleAttribute)
        return subrole == kAXSecureTextFieldSubrole || role == "AXSecureTextField"
    }

    private static func selectedRange(of element: AXUIElement) -> CFRange? {
        var raw: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &raw) == .success,
              let raw, CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
        var range = CFRange()
        return AXValueGetValue(raw as! AXValue, .cfRange, &range) ? range : nil
    }

    /// The bottom-left of the caret (or selection), in Cocoa coordinates.
    private static func caretPoint(_ element: AXUIElement) -> NSPoint? {
        guard var range = selectedRange(of: element), let rangeValue = AXValueCreate(.cfRange, &range) else { return nil }
        var raw: CFTypeRef?
        guard AXUIElementCopyParameterizedAttributeValue(element, kAXBoundsForRangeParameterizedAttribute as CFString,
                                                         rangeValue, &raw) == .success,
              let raw, CFGetTypeID(raw) == AXValueGetTypeID() else { return nil }
        var rect = CGRect.zero
        guard AXValueGetValue(raw as! AXValue, .cgRect, &rect), rect != .zero else { return nil }
        // Accessibility measures from the top of the main screen; Cocoa from the bottom.
        let mainHeight = NSScreen.screens.first?.frame.height ?? 0
        return NSPoint(x: rect.minX, y: mainHeight - rect.maxY)
    }

    private static let browserIDs: Set<String> = [
        "com.google.Chrome", "com.google.Chrome.canary", "com.google.Chrome.beta", "com.apple.Safari",
        "com.apple.SafariTechnologyPreview", "org.mozilla.firefox", "com.microsoft.edgemac",
        "com.brave.Browser", "company.thebrowser.Browser", "com.operasoftware.Opera", "com.vivaldi.Vivaldi",
        "org.chromium.Chromium"
    ]

    private static func isWebOrElectron(_ app: NSRunningApplication) -> Bool {
        if let id = app.bundleIdentifier, browserIDs.contains(id) { return true }
        guard let url = app.bundleURL else { return false }
        let electron = url.appendingPathComponent("Contents/Frameworks/Electron Framework.framework")
        return FileManager.default.fileExists(atPath: electron.path)
    }
}
