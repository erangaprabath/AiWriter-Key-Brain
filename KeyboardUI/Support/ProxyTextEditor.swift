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
    /// was copied (so iOS shows no paste notice). nil without Full Access, and
    /// nil when what was copied is a link (nothing to reply to).
    var copyCount: Int? { get }

    /// Whether iOS's own keyboard would be dark here. Like Apple's keyboard,
    /// this follows the text field (apps such as dark chat screens ask for a
    /// dark keyboard) and otherwise the iPhone's light/dark setting.
    var prefersDarkKeyboard: Bool { get }

    /// The field is for a card number, a one-time code or a password: AI
    /// tools stay off there (typing still works).
    /// Autocorrect may change words here: false where the field turned it
    /// off, and in web and email address fields.
    var allowsAutocorrection: Bool { get }

    var isSensitiveField: Bool { get }

    // Cut, copy and paste (all need Full Access, like any keyboard).

    /// The text selected in the field, if any.
    var selectedText: String? { get }
    /// There's text or a link on the clipboard to paste (reads nothing).
    var canPaste: Bool { get }
    /// What's on the clipboard, read only when the user taps Paste.
    func clipboardText() -> String?
    func copyToClipboard(_ text: String)
    /// Like copyCount, but for a copied link (nil otherwise).
    var linkCopyCount: Int? { get }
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

    /// Deletes until the old text is gone, not a set number of times: in
    /// Sinhala, Tamil, Hindi… one backspace removes one vowel sign, not a whole
    /// letter ("මං" takes two), so counting letters left pieces in front.
    func replaceContextBefore(with newText: String) {
        let existing = contextBeforeInput
        guard !existing.isEmpty else {
            proxy.insertText(newText)
            return
        }
        proxy.deleteBackward()
        var remaining = contextBeforeInput
        if remaining == existing {
            // This field doesn't report the change right away: count letters.
            for _ in 1..<existing.count { proxy.deleteBackward() }
        } else {
            // Never more backspaces than code points, and stop if the text
            // left isn't the start of what was there (something else changed).
            var budget = existing.unicodeScalars.count - 1
            while !remaining.isEmpty, budget > 0,
                  existing.unicodeScalars.starts(with: remaining.unicodeScalars) {
                proxy.deleteBackward()
                budget -= 1
                remaining = contextBeforeInput
            }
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
        // Password managers (1Password, Bitwarden…) and banking apps mark what
        // they copy as private: never read it.
        if UIPasteboard.general.contains(pasteboardTypes: Self.privateCopyTypes) { return nil }
        return UIPasteboard.general.string
    }

    /// Pasteboard types that mark a copied item as private (nspasteboard.org).
    private static let privateCopyTypes = ["org.nspasteboard.ConcealedType"]

    var isSensitiveField: Bool {
        if proxy.isSecureTextEntry == true { return true }
        guard let type = proxy.textContentType ?? nil else { return false }
        return [.creditCardNumber, .oneTimeCode, .password, .newPassword,
                .creditCardSecurityCode, .creditCardExpiration].contains(type)
    }

    /// `hasStrings` asks another process and can take a while, so it's only
    /// asked again when the clipboard has actually changed.
    private var checkedChangeCount: Int?
    private var clipboardHasStrings = false

    private var clipboardHasURLs = false

    var copyCount: Int? {
        guard checkClipboard() else { return nil }
        return clipboardHasStrings && !clipboardHasURLs ? UIPasteboard.general.changeCount : nil
    }

    var linkCopyCount: Int? {
        guard checkClipboard() else { return nil }
        return clipboardHasURLs ? UIPasteboard.general.changeCount : nil
    }

    var canPaste: Bool {
        checkClipboard() && (clipboardHasStrings || clipboardHasURLs)
    }

    /// Asks what kind of thing is on the clipboard when it has changed. A
    /// copied link (Copy Link, Safari's address) carries a URL type: checking
    /// types reads nothing, so iOS shows no paste notice. False without Full Access.
    private func checkClipboard() -> Bool {
        guard hasFullAccess else { return false }
        let count = UIPasteboard.general.changeCount
        if count != checkedChangeCount {
            checkedChangeCount = count
            clipboardHasStrings = UIPasteboard.general.hasStrings
            clipboardHasURLs = UIPasteboard.general.hasURLs
        }
        return true
    }

    var selectedText: String? {
        guard let text = proxy.selectedText, !text.isEmpty else { return nil }
        return text
    }

    /// For Paste: unlike copiedText(), this includes what password managers
    /// copy (pasting a password is what they're for). It goes into the field,
    /// never to the AI.
    func clipboardText() -> String? {
        guard hasFullAccess else { return nil }
        return UIPasteboard.general.string ?? UIPasteboard.general.url?.absoluteString
    }

    func copyToClipboard(_ text: String) {
        guard hasFullAccess else { return }
        UIPasteboard.general.string = text
    }

    var prefersDarkKeyboard: Bool {
        switch proxy.keyboardAppearance ?? .default {
        case .dark: return true      // the app asked for a dark keyboard
        case .light: return false    // the app asked for a light one
        default: return controller?.traitCollection.userInterfaceStyle == .dark
        }
    }

    var allowsAutocorrection: Bool {
        if proxy.autocorrectionType == .no { return false }
        switch proxy.keyboardType ?? .default {
        case .URL, .emailAddress, .numberPad, .phonePad, .decimalPad, .asciiCapableNumberPad: return false
        default: return !isSensitiveField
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
