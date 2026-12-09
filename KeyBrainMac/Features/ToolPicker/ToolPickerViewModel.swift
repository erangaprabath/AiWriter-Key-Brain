//
//  ToolPickerViewModel.swift
//  KeyBrainMac — Features/ToolPicker
//
//  The small list of AI tools that opens at the cursor with the second
//  shortcut. ↑/↓ and Return, a number key, or a click picks a tool; Esc or a
//  click elsewhere closes it.
//

import AppKit
import Carbon.HIToolbox
import Combine
import SwiftUI

// MARK: - State Enums

struct ToolList {
    let tools: [RefineMode]
    var highlighted: Int
    /// The shortcut that opened the picker, shown in its header.
    let shortcut: String
}

enum ToolsState {
    case loading
    case data(ToolList)
    case failure(Error)
}

// MARK: - ViewState

struct ToolPickerViewState {
    var tools: ToolsState = .loading
}

// MARK: - ViewModel

@MainActor
final class ToolPickerViewModel: ObservableObject {

    @Published var viewState = ToolPickerViewState()

    var onPick: (RefineMode) -> Void = { _ in }
    var onClose: () -> Void = {}

    func load(_ tools: [RefineMode]) {
        viewState.tools = .data(ToolList(tools: tools, highlighted: 0,
                                         shortcut: ShortcutStore.shortcut(for: .toolPicker).displayString))
    }

    /// The mouse moved over a row.
    func highlight(_ index: Int) {
        guard case .data(var list) = viewState.tools, list.highlighted != index else { return }
        list.highlighted = index
        viewState.tools = .data(list)
    }

    func pick(_ mode: RefineMode) {
        onPick(mode)
    }

    /// Handles a key press. True when it was used.
    func handle(_ event: NSEvent) -> Bool {
        guard case .data(var list) = viewState.tools else { return false }
        switch Int(event.keyCode) {
        case kVK_Escape:
            onClose()
        case kVK_UpArrow:
            list.highlighted = (list.highlighted - 1 + list.tools.count) % list.tools.count
            viewState.tools = .data(list)
        case kVK_DownArrow, kVK_Tab:
            list.highlighted = (list.highlighted + 1) % list.tools.count
            viewState.tools = .data(list)
        case kVK_Return, kVK_ANSI_KeypadEnter, kVK_Space:
            pick(list.tools[list.highlighted])
        default:
            guard let number = Int(event.charactersIgnoringModifiers ?? ""),
                  (1...list.tools.count).contains(number) else { return false }
            pick(list.tools[number - 1])
        }
        return true
    }
}

// MARK: - Panel

@MainActor
final class ToolPickerController {

    static let shared = ToolPickerController()

    private let viewModel = ToolPickerViewModel()
    private lazy var panel = FloatingPanel(focusable: true) { ToolPickerView(viewModel: viewModel) }
    private var keyMonitor: Any?
    private var clickMonitor: Any?

    var isOpen: Bool { panel.isVisible }

    func show(at point: NSPoint, onPick: @escaping (RefineMode) -> Void) {
        viewModel.load(MacRefineEngine.tools)
        viewModel.onClose = { [weak self] in self?.close() }
        viewModel.onPick = { [weak self] mode in
            self?.close()
            onPick(mode)
        }
        panel.show(below: point)

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.panel.isKeyWindow else { return event }
            return self.viewModel.handle(event) ? nil : event
        }
        // A click in another app closes the picker.
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor in self?.close() }
        }
    }

    func close() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        if let clickMonitor { NSEvent.removeMonitor(clickMonitor) }
        keyMonitor = nil
        clickMonitor = nil
        panel.orderOut(nil)
    }
}
