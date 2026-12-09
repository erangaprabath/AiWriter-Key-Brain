//
//  TextConverter.swift
//  KeyBrainMac — Services
//
//  One conversion: read the focused field (selection, else the whole field),
//  run the AI tool, put the result in its place, and keep the original for
//  Undo for a few seconds.
//
//  Native apps: Accessibility reads and writes the field directly.
//  Browsers, Electron apps, and fields Accessibility can't change: ⌘C / ⌘V
//  with the user's clipboard put back afterwards.
//

import AppKit
import Carbon.HIToolbox
import Combine

enum ConversionPhase {
    case idle
    case working(RefineMode)
    /// `result` is the new text, for the island's preview.
    case done(RefineMode, canUndo: Bool, result: String)
    case undone
    case failed(Error)
}

enum ConversionError: LocalizedError {
    case noPermission
    case noFocusedApp
    case secureField
    case nothingToConvert
    case tooMuchSelected
    case undoFailed

    /// The error needs a fix in Settings (permission, key) rather than a retry.
    static func needsSetup(_ error: Error) -> Bool {
        if case ConversionError.noPermission = error { return true }
        if let ownKey = error as? OwnKeyError {
            switch ownKey {
            case .missingKey, .rejected, .keyBrainAINotIncluded, .modelUnavailable, .noCredit: return true
            default: return false
            }
        }
        return false
    }

    var errorDescription: String? {
        switch self {
        case .noPermission:
            return "Key Brain needs Accessibility access. Turn it on in System Settings › Privacy & Security › Accessibility."
        case .noFocusedApp:
            return "Click into a text field first."
        case .secureField:
            return "Key Brain never reads password fields."
        case .nothingToConvert:
            return "Type something first, then press the shortcut."
        case .tooMuchSelected:
            return "This app selected more than your message. Select the text you want to convert, then try again."
        case .undoFailed:
            return "Couldn't put the original text back. Try ⌘Z."
        }
    }
}

final class TextConverter {

    static let shared = TextConverter()

    /// How long Undo stays available after a conversion.
    static let undoWindow: Duration = .seconds(8)

    let phase = CurrentValueSubject<ConversionPhase, Never>(.idle)
    /// Where the bubble shows (near the caret of the last target).
    private(set) var anchor: NSPoint = .zero

    private enum UndoRecord {
        /// Written through Accessibility: write the original back.
        case accessibility(AXUIElement, FieldSnapshot, NSRunningApplication)
        /// Pasted: the app's own ⌘Z takes the paste back.
        case keystroke(NSRunningApplication)
    }

    private var undoRecord: UndoRecord?
    private var lastResult = ""
    private var running: Task<Void, Never>?
    private var resetTask: Task<Void, Never>?

    private init() {}

    var canUndo: Bool { undoRecord != nil }
    var isWorking: Bool { running != nil }

    // MARK: - Convert

    /// Runs `mode` on the focused field. `target` is passed when it was
    /// captured earlier (the tool picker reads it before it opens).
    func run(_ mode: RefineMode, target: TextTarget? = nil) {
        guard running == nil else { return }
        let target = target ?? FocusedText.captureTarget()
        running = Task {
            await perform(mode, target: target)
            running = nil
        }
    }

    private func perform(_ mode: RefineMode, target: TextTarget?) async {
        guard AccessibilityPermission.isGranted else {
            AccessibilityPermission.request()
            return finish(.failed(ConversionError.noPermission))
        }
        guard let target else { return finish(.failed(ConversionError.noFocusedApp)) }
        anchor = target.anchor
        guard !target.isSecure else { return finish(.failed(ConversionError.secureField)) }

        undoRecord = nil
        RemoteConfigStore.shared.refreshIfStale()
        set(.working(mode))
        DebugLog.log("convert \(mode.rawValue) in \(target.app.bundleIdentifier ?? "?") element=\(target.element != nil) prefersPaste=\(target.prefersPaste)")

        do {
            if !target.prefersPaste, let element = target.element,
               let snapshot = FocusedText.snapshot(of: element) {
                try await convertWithAccessibility(element, snapshot: snapshot, mode: mode, target: target)
            } else {
                try await convertWithClipboard(mode: mode, target: target)
            }
            finish(.done(mode, canUndo: undoRecord != nil, result: lastResult))
        } catch is CancellationError {
            finish(.idle)
        } catch {
            finish(.failed(error))
        }
    }

    private func convertWithAccessibility(_ element: AXUIElement, snapshot: FieldSnapshot,
                                          mode: RefineMode, target: TextTarget) async throws {
        let input = snapshot.hasSelection ? snapshot.selectedText : snapshot.value
        guard !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            // Some fields report an empty value they really have: try copying.
            return try await convertWithClipboard(mode: mode, target: target)
        }
        guard input.count <= Self.maxLength else { throw ConversionError.tooMuchSelected }
        let result = try await MacRefineEngine.service.refine(input, mode: mode)
        lastResult = result

        let replaced = snapshot.hasSelection
            ? FocusedText.replaceSelection(in: element, with: result, before: snapshot)
            : FocusedText.replaceValue(in: element, with: result, before: snapshot.value)
        DebugLog.log("AX path, selection=\(snapshot.hasSelection), replaced=\(replaced), field now: \(FocusedText.currentValue(of: element) ?? "nil")")
        if replaced {
            undoRecord = .accessibility(element, snapshot, target.app)
            return
        }

        // The field didn't take the new text: paste it instead.
        await bringToFront(target.app)
        await KeySender.waitForModifiersReleased()
        if !snapshot.hasSelection { KeySender.press(kVK_ANSI_A, flags: .maskCommand) }
        let clipboard = PasteboardSnapshot.take()
        await PasteboardFallback.paste(result)
        clipboard.restore()
        undoRecord = .keystroke(target.app)
    }

    private func convertWithClipboard(mode: RefineMode, target: TextTarget) async throws {
        await bringToFront(target.app)
        let clipboard = PasteboardSnapshot.take()
        guard let copied = await PasteboardFallback.copyText(),
              !copied.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            clipboard.restore()
            throw ConversionError.nothingToConvert
        }

        // ⌘A can select a whole page (chat history included) instead of just
        // the message box. When Accessibility can read the box, the copy
        // must not be much bigger than it.
        if copied.selectedAll, let fieldText = fieldText(of: target), !fieldText.isEmpty,
           copied.text.count > fieldText.count + 40 {
            clipboard.restore()
            KeySender.press(kVK_RightArrow)
            throw ConversionError.tooMuchSelected
        }
        guard copied.text.count <= Self.maxLength else {
            clipboard.restore()
            if copied.selectedAll { KeySender.press(kVK_RightArrow) }
            throw ConversionError.tooMuchSelected
        }

        let result: String
        do {
            result = try await MacRefineEngine.service.refine(copied.text, mode: mode)
            lastResult = result
        } catch {
            clipboard.restore()
            // Don't leave the whole field selected: the next key press would replace it.
            if copied.selectedAll { KeySender.press(kVK_RightArrow) }
            throw error
        }

        await bringToFront(target.app)
        await PasteboardFallback.paste(result)
        clipboard.restore()
        DebugLog.log("clipboard path, selectedAll=\(copied.selectedAll), copied: \(copied.text) → \(result)")
        undoRecord = .keystroke(target.app)
    }

    // MARK: - Undo

    func undo() {
        guard let record = undoRecord, running == nil else { return }
        undoRecord = nil
        running = Task {
            switch record {
            case .accessibility(let element, let snapshot, let app):
                if !FocusedText.restore(snapshot, in: element) {
                    await bringToFront(app)
                    await KeySender.waitForModifiersReleased()
                    KeySender.press(kVK_ANSI_Z, flags: .maskCommand)
                }
            case .keystroke(let app):
                await bringToFront(app)
                await KeySender.waitForModifiersReleased()
                KeySender.press(kVK_ANSI_Z, flags: .maskCommand)
            }
            DebugLog.log("undone")
            finish(.undone)
            running = nil
        }
    }

    // MARK: - Helpers

    /// Longer text than this is never sent (a whole document or page selected by mistake).
    static let maxLength = 5000

    private func fieldText(of target: TextTarget) -> String? {
        guard let element = target.element else { return nil }
        return FocusedText.snapshot(of: element)?.value
    }

    private func bringToFront(_ app: NSRunningApplication) async {
        guard NSWorkspace.shared.frontmostApplication?.processIdentifier != app.processIdentifier else { return }
        app.activate()
        try? await Task.sleep(for: .milliseconds(200))
    }

    private func set(_ newPhase: ConversionPhase) {
        resetTask?.cancel()
        phase.send(newPhase)
    }

    /// Shows the result, then goes back to idle after a moment (Undo expires).
    private func finish(_ newPhase: ConversionPhase) {
        if case .failed(let error) = newPhase { DebugLog.log("failed: \(error.localizedDescription)") }
        set(newPhase)
        let delay: Duration
        switch newPhase {
        case .idle, .working: return
        case .done: delay = Self.undoWindow
        case .undone: delay = .milliseconds(1500)
        case .failed: delay = .seconds(5)
        }
        resetTask = Task {
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            undoRecord = nil
            phase.send(.idle)
        }
    }
}
