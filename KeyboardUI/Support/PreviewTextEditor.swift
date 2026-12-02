//
//  PreviewTextEditor.swift
//  KeyboardUI (shared)
//
//  A ProxyTextEditor backed by an in-memory string, so the keyboard can be
//  shown and used *inside the container app* (a live preview / try-it field)
//  without a real UITextDocumentProxy. The extension uses DocumentProxyEditor;
//  the app's preview uses this.
//

import Foundation
import Combine

@MainActor
final class PreviewTextEditor: ObservableObject, ProxyTextEditor {

    /// The visible text. The cursor is always at the end in this simple model.
    @Published var text: String

    init(text: String = "") {
        self.text = text
    }

    var contextBeforeInput: String { text }

    func insertText(_ newText: String) {
        text.append(newText)
    }

    func deleteBackward() {
        guard !text.isEmpty else { return }
        text.removeLast()
    }

    func replaceContextBefore(with newText: String) {
        text = newText
    }

    func advanceToNextInputMode() {
        // No system keyboard switching inside the preview.
    }

    var needsInputModeSwitchKey: Bool { false }
    var returnKeyTitle: String { "return" }
    var hasFullAccess: Bool { true }
    /// The preview's cursor always sits at the end.
    func moveCursor(by offset: Int) {}

    /// A sample message, so the preview's Reply tab can be tried without copying.
    func copiedText() -> String? { "Are you coming to the office tomorrow for the review?" }

    /// The preview never offers the "Reply to copied message" button.
    var copyCount: Int? { nil }

    /// Set by the app to the iPhone's own light/dark setting, so the preview
    /// shows what the real keyboard will look like (the app itself is light).
    var prefersDarkKeyboard = false
}
