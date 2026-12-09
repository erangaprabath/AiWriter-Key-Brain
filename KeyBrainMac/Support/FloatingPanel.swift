//
//  FloatingPanel.swift
//  KeyBrainMac — Support
//
//  A small borderless panel that floats over every app without making Key
//  Brain the active app, so the user's app keeps its text field and focus.
//  Used for the "working…" bubble and the tool picker.
//

import AppKit
import SwiftUI

final class FloatingPanel: NSPanel {

    private let focusable: Bool

    init<Content: View>(focusable: Bool, @ViewBuilder content: () -> Content) {
        self.focusable = focusable
        super.init(contentRect: NSRect(x: 0, y: 0, width: 200, height: 40),
                   styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
                   backing: .buffered, defer: true)
        isFloatingPanel = true
        level = .popUpMenu
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false // the SwiftUI content draws its own soft shadow
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        let host = NSHostingController(rootView: content())
        host.sizingOptions = [.preferredContentSize]
        contentViewController = host
    }

    override var canBecomeKey: Bool { focusable }
    override var canBecomeMain: Bool { false }

    /// Shows the panel just below `point` (Cocoa screen coordinates), kept on screen.
    func show(below point: NSPoint) {
        layoutIfNeeded()
        let size = contentViewController?.view.fittingSize ?? frame.size
        let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main
        var origin = NSPoint(x: point.x, y: point.y - size.height - 6)
        if let visible = screen?.visibleFrame {
            origin.x = min(max(origin.x, visible.minX + 8), visible.maxX - size.width - 8)
            if origin.y < visible.minY + 8 { origin.y = point.y + 24 }
            origin.y = min(origin.y, visible.maxY - size.height - 8)
        }
        setFrame(NSRect(origin: origin, size: size), display: true)
        if focusable {
            makeKeyAndOrderFront(nil)
        } else {
            orderFrontRegardless()
        }
    }
}
