//
//  ProxyTextEditor.swift
//  AiWriterKeyboard — Support
//
//  Bridges the SwiftUI keyboard to UIKit's text document proxy. The keyboard
//  UI depends only on this protocol, so it stays free of UIInputViewController
//  details and is previewable/testable with a mock.
//

import UIKit

@MainActor
protocol ProxyTextEditor: AnyObject {
    /// Text between the start of the current context and the cursor.
    /// The system may limit this to the current paragraph.
    var contextBeforeInput: String { get }

    func insertText(_ text: String)
    func deleteBackward()

    /// Delete the entire before-cursor context and insert `newText` in its place.
    /// Used when applying an AI refinement.
    func replaceContextBefore(with newText: String)

    /// Switch to the next system keyboard (🌐).
    func advanceToNextInputMode()

    /// Whether the keyboard must show its own globe key (false on devices
    /// where iOS draws one below the keyboard).
    var needsInputModeSwitchKey: Bool { get }

    /// The return key for the host field, as an English id ("send", "search"…).
    /// Not shown as is: KeyboardReturnKeyText turns it into the localized caption.
    var returnKeyTitle: String { get }

    /// Whether the keyboard has Full Access (needed for AI tools).
    var hasFullAccess: Bool { get }

    /// Move the cursor left (negative) or right (positive) by characters.
    func moveCursor(by offset: Int)

    /// The text the user copied (for reply suggestions), or nil. Read only
    /// when the user asks for replies; needs Full Access.
    func copiedText() -> String?

    /// Changes every time anything is copied. Checking it doesn't read what
    /// was copied (so iOS shows no paste notice). nil without Full Access.
    var copyCount: Int? { get }

    /// Whether iOS's own keyboard would be dark here. Like Apple's keyboard,
    /// this follows the text field (apps such as dark chat screens ask for a
    /// dark keyboard) and otherwise the iPhone's light/dark setting.
    var prefersDarkKeyboard: Bool { get }
}

/// Concrete editor backed by a live `UITextDocumentProxy`.
@MainActor
final class DocumentProxyEditor: ProxyTextEditor {

    private let proxy: UITextDocumentProxy
    private weak var controller: UIInputViewController?

    init(proxy: UITextDocumentProxy, controller: UIInputViewController?) {
        self.proxy = proxy
        self.controller = controller
    }

    var contextBeforeInput: String {
        proxy.documentContextBeforeInput ?? ""
    }

    func insertText(_ text: String) {
        proxy.insertText(text)
    }

    func deleteBackward() {
        proxy.deleteBackward()
    }

    func replaceContextBefore(with newText: String) {
        let existing = contextBeforeInput
        for _ in 0..<existing.count {
            proxy.deleteBackward()
        }
        proxy.insertText(newText)
    }

    func advanceToNextInputMode() {
        controller?.advanceToNextInputMode()
    }

    var needsInputModeSwitchKey: Bool {
        controller?.needsInputModeSwitchKey ?? true
    }

    var hasFullAccess: Bool {
        controller?.hasFullAccess ?? false
    }

    func moveCursor(by offset: Int) {
        proxy.adjustTextPosition(byCharacterOffset: offset)
    }

    func copiedText() -> String? {
        // Without Full Access a keyboard can't read the pasteboard.
        guard hasFullAccess, UIPasteboard.general.hasStrings else { return nil }
        return UIPasteboard.general.string
    }

    var copyCount: Int? {
        guard hasFullAccess, UIPasteboard.general.hasStrings else { return nil }
        return UIPasteboard.general.changeCount
    }

    var prefersDarkKeyboard: Bool {
        switch proxy.keyboardAppearance ?? .default {
        case .dark: return true      // the app asked for a dark keyboard
        case .light: return false    // the app asked for a light one
        default: return controller?.traitCollection.userInterfaceStyle == .dark
        }
    }

    var returnKeyTitle: String {
        switch proxy.returnKeyType ?? .default {
        case .go: return "go"
        case .google, .yahoo, .search: return "search"
        case .join: return "join"
        case .next: return "next"
        case .route: return "route"
        case .send: return "send"
        case .done: return "done"
        case .continue: return "continue"
        default: return "return"
        }
    }
}
