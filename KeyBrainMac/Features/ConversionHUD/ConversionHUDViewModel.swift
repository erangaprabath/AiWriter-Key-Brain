//
//  ConversionHUDViewModel.swift
//  KeyBrainMac — Features/ConversionHUD
//
//  What Key Brain is doing, shown either as a Dynamic Island that grows out
//  of the notch, or as a small bubble next to the cursor (Settings ›
//  Appearance). Both read the same state: the tool working, then "Converted
//  to English" with a preview and Undo, or what went wrong.
//

import AppKit
import Combine
import Foundation
import SwiftUI

// MARK: - State Enums

struct HUDResult: Identifiable {
    let id = UUID()
    let message: String
    /// The new text (the island shows its start).
    let preview: String
    let canUndo: Bool
    /// How long Undo stays, for the countdown ring.
    let undoSeconds: Double
}

enum HUDStatusState {
    case loading
    case data(HUDResult)
    case failure(Error)
}

/// The tool being run (its icon and name).
enum HUDToolState {
    case loading
    case data(RefineMode)
    case failure(Error)
}

/// The notch the island grows out of, and whether it is open.
struct IslandMetrics: Equatable {
    /// Notch size on this screen; on screens without one the island starts as a dot.
    let notchWidth: CGFloat
    let notchHeight: CGFloat
    let hasNotch: Bool
    let isOpen: Bool

    static let closed = IslandMetrics(notchWidth: 180, notchHeight: 32, hasNotch: false, isOpen: false)
}

enum IslandState {
    case loading
    case data(IslandMetrics)
    case failure(Error)
}

// MARK: - ViewState

struct ConversionHUDViewState {
    var tool: HUDToolState = .loading
    var status: HUDStatusState = .loading
    var island: IslandState = .data(.closed)
}

// MARK: - ViewModel

@MainActor
final class ConversionHUDViewModel: ObservableObject {

    @Published var viewState = ConversionHUDViewState()

    private let converter: TextConverter

    init(converter: TextConverter? = nil) {
        self.converter = converter ?? .shared
    }

    /// Shows `phase`. Returns false when Key Brain has nothing to show.
    func apply(_ phase: ConversionPhase) -> Bool {
        switch phase {
        case .idle:
            return false
        case .working(let mode):
            viewState.tool = .data(mode)
            viewState.status = .loading
        case .done(let mode, let canUndo, let result):
            viewState.tool = .data(mode)
            viewState.status = .data(HUDResult(message: MacRefineEngine.doneMessage(for: mode), preview: result,
                                               canUndo: canUndo,
                                               undoSeconds: Double(TextConverter.undoWindow.components.seconds)))
        case .undone:
            viewState.status = .data(HUDResult(message: "Original text is back", preview: "",
                                               canUndo: false, undoSeconds: 0))
        case .failed(let error):
            viewState.status = .failure(error)
        }
        return true
    }

    func setIsland(_ metrics: IslandMetrics) {
        viewState.island = .data(metrics)
    }

    func undo() {
        converter.undo()
    }

    func openSettings() {
        AppCoordinator.shared.showSettings()
    }
}

// MARK: - Presentation

/// Shows the island or the bubble as conversions run.
@MainActor
final class ConversionHUDController {

    static let shared = ConversionHUDController()

    private let viewModel = ConversionHUDViewModel()
    private lazy var bubble = FloatingPanel(focusable: false) { ConversionHUDView(viewModel: viewModel) }
    private lazy var island = IslandPanel { DynamicIslandView(viewModel: viewModel) }
    private var subscription: AnyCancellable?
    private var hideTask: Task<Void, Never>?

    func start() {
        let converter = TextConverter.shared
        subscription = converter.phase
            .receive(on: RunLoop.main)
            .sink { [weak self] phase in self?.update(phase, anchor: converter.anchor) }
    }

    /// Settings › Appearance › Preview: a pretend conversion.
    func preview() {
        Task {
            update(.working(.transliterate), anchor: NSEvent.mouseLocation)
            try? await Task.sleep(for: .seconds(1.6))
            update(.done(.transliterate, canUndo: true, result: "can't make it tmrw bro, got too much work"),
                   anchor: NSEvent.mouseLocation)
            try? await Task.sleep(for: .seconds(3.5))
            update(.idle, anchor: .zero)
        }
    }

    private func update(_ phase: ConversionPhase, anchor: NSPoint) {
        let showing = viewModel.apply(phase)
        switch ProgressStyle.current {
        case .island:
            bubble.orderOut(nil)
            showIsland(showing, phase: phase, near: anchor)
        case .cursor:
            showIsland(false, phase: .idle, near: anchor)
            guard showing else { return bubble.orderOut(nil) }
            bubble.show(below: anchor)
            // The new content may have a new size: place it again once SwiftUI has laid it out.
            DispatchQueue.main.async { [bubble] in bubble.show(below: anchor) }
        }
    }

    private func showIsland(_ open: Bool, phase: ConversionPhase, near anchor: NSPoint) {
        hideTask?.cancel()
        let screen = NSScreen.screens.first(where: { $0.frame.contains(anchor) }) ?? NSScreen.main
        guard let screen else { return }
        if open {
            island.place(on: screen)
            island.orderFrontRegardless()
        }
        viewModel.setIsland(Self.metrics(for: screen, open: open))
        // Buttons (Undo, Fix) need clicks; otherwise clicks go to the menu bar below.
        switch phase {
        case .done(_, true, _), .failed: island.ignoresMouseEvents = false
        default: island.ignoresMouseEvents = true
        }
        if !open {
            // Let it shrink back into the notch, then take the window away.
            hideTask = Task { [island] in
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled else { return }
                island.orderOut(nil)
            }
        }
    }

    private static func metrics(for screen: NSScreen, open: Bool) -> IslandMetrics {
        let notchHeight = screen.safeAreaInsets.top
        if notchHeight > 0, let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea {
            let width = screen.frame.width - left.width - right.width
            return IslandMetrics(notchWidth: width, notchHeight: notchHeight, hasNotch: true, isOpen: open)
        }
        let menuBar = screen.frame.maxY - screen.visibleFrame.maxY
        return IslandMetrics(notchWidth: 120, notchHeight: max(menuBar, 24), hasNotch: false, isOpen: open)
    }
}

/// A clear window across the top centre of the screen, above the menu bar,
/// that the island draws in.
final class IslandPanel: NSPanel {

    static let size = NSSize(width: 560, height: 190)

    init<Content: View>(@ViewBuilder content: () -> Content) {
        super.init(contentRect: NSRect(origin: .zero, size: Self.size),
                   styleMask: [.nonactivatingPanel, .borderless],
                   backing: .buffered, defer: true)
        isFloatingPanel = true
        level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        ignoresMouseEvents = true
        let host = NSHostingView(rootView: content())
        host.frame = NSRect(origin: .zero, size: Self.size)
        contentView = host
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    func place(on screen: NSScreen) {
        let origin = NSPoint(x: screen.frame.midX - Self.size.width / 2, y: screen.frame.maxY - Self.size.height)
        setFrame(NSRect(origin: origin, size: Self.size), display: false)
    }
}
