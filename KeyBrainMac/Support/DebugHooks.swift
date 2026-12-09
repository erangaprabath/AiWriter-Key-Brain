//
//  DebugHooks.swift
//  KeyBrainMac — Support
//
//  Debug builds only: lets a script run a tool on the focused field without
//  pressing the shortcut, and prints what happened, for testing.
//
//    Post the distributed notification "com.BigDream.keyBrain.mac.debug"
//    with object "transliterate" (any RefineMode id), "undo" or "picker".
//

import AppKit
import SwiftUI

enum DebugLog {
    static func log(_ message: @autoclosure () -> String) {
        #if DEBUG
        print("[KeyBrain] \(message())")
        fflush(stdout)
        #endif
    }
}

enum DebugHooks {
    static func install() {
        #if DEBUG
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name("com.BigDream.keyBrain.mac.debug"), object: nil, queue: .main
        ) { note in
            let command = note.object as? String ?? ""
            Task { @MainActor in
                DebugLog.log("debug command: \(command)")
                switch command {
                case "undo": TextConverter.shared.undo()
                case "picker": AppCoordinator.shared.showToolPicker()
                case "probe":
                    let target = FocusedText.captureTarget()
                    let value = target?.element.flatMap { FocusedText.snapshot(of: $0)?.value } ?? "nil"
                    DebugLog.log("probe \(target?.app.bundleIdentifier ?? "?"): \(value)")
                case "focustextarea":
                    // Focuses the first text area in the frontmost window (web pages included).
                    if let app = NSWorkspace.shared.frontmostApplication {
                        let root = AXUIElementCreateApplication(app.processIdentifier)
                        let found = findTextArea(in: root, depth: 0)
                        if let found { AXUIElementSetAttributeValue(found, kAXFocusedAttribute as CFString, kCFBooleanTrue) }
                        DebugLog.log("focustextarea found=\(found != nil)")
                    }
                case let command where command.hasPrefix("refine:"):
                    // "refine:<mode>|<text>": runs the real AI on the text only (no field, no screen).
                    let body = command.dropFirst("refine:".count)
                    let parts = body.split(separator: "|", maxSplits: 1).map(String.init)
                    guard parts.count == 2, let mode = RefineMode(rawValue: parts[0]) else { break }
                    let provider = OwnKeySetup().provider
                    let model = OwnKeyRouting.model(for: provider)
                    let started = Date()
                    do {
                        let result = try await MacRefineEngine.service.refine(parts[1], mode: mode)
                        DebugLog.log(String(format: "refine %@ [%@ %@ %.1fs]\n   in:  %@\n   out: %@",
                                            mode.rawValue, provider.shortName, model,
                                            Date().timeIntervalSince(started), parts[1], result))
                    } catch {
                        DebugLog.log("refine \(mode.rawValue) [\(provider.shortName) \(model)] FAILED: \(error.localizedDescription)")
                    }
                case "presshotkey":
                    // A real ⌃Space key press, as if typed (tests the Carbon shortcut too).
                    KeySender.press(49, flags: .maskControl)
                case let command where command.hasPrefix("snapshot:"):
                    await snapshotAll(to: String(command.dropFirst("snapshot:".count)))
                default: TextConverter.shared.run(RefineMode(rawValue: command) ?? .transliterate)
                }
            }
        }
        #endif
    }

    #if DEBUG
    /// Saves PNGs of every screen to `dir`, for checking the design without
    /// Screen Recording permission.
    @MainActor
    private static func snapshotAll(to dir: String) async {
        try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)

        let hud = ConversionHUDViewModel()
        let phases: [(String, ConversionPhase)] = [
            ("hud-working", .working(.transliterate)),
            ("hud-done", .done(.transliterate, canUndo: true, result: "can't make it tmrw bro, got too much work")),
            ("hud-error-key", .failed(OwnKeyError.missingKey)),
            ("hud-error-field", .failed(ConversionError.nothingToConvert))
        ]
        for (name, phase) in phases {
            _ = hud.apply(phase)
            render(ConversionHUDView(viewModel: hud), to: "\(dir)/\(name).png")
        }

        let island = ConversionHUDViewModel()
        let screen = NSScreen.main
        let notch = screen?.safeAreaInsets.top ?? 0
        let notchWidth = (screen?.auxiliaryTopLeftArea).flatMap { left in
            (screen?.auxiliaryTopRightArea).map { right in screen!.frame.width - left.width - right.width }
        } ?? 180
        island.setIsland(IslandMetrics(notchWidth: notchWidth, notchHeight: notch > 0 ? notch : 32,
                                       hasNotch: notch > 0, isOpen: true))
        let islandPhases: [(String, ConversionPhase)] = [
            ("island-working", .working(.transliterate)),
            ("island-done", .done(.transliterate, canUndo: true, result: "can't make it tmrw bro, got too much work")),
            ("island-error", .failed(OwnKeyError.missingKey))
        ]
        for (name, phase) in islandPhases {
            _ = island.apply(phase)
            render(DynamicIslandView(viewModel: island), to: "\(dir)/\(name).png", dark: true)
        }

        let settings = SettingsViewModel()
        settings.load()
        let noActions = SettingsActions(openAccessibility: {}, selectProvider: { _ in }, saveKey: { _ in },
                                        removeKey: {}, dismissKeyError: {}, selectModel: { _ in },
                                        recordShortcut: { _ in }, resetShortcuts: {}, selectTyping: { _ in },
                                        setTestMode: { _ in }, selectProgressStyle: { _ in }, previewProgress: {},
                                        setOpensAtLogin: { _ in }, dismissAppearanceError: {})
        for pane in SettingsPane.allCases {
            render(SettingsPaneView(pane: pane, state: settings.viewState, actions: noActions)
                .frame(width: 600, height: 560), to: "\(dir)/settings-\(pane.rawValue).png")
        }

        let picker = ToolPickerViewModel()
        picker.load(MacRefineEngine.tools)
        render(ToolPickerView(viewModel: picker), to: "\(dir)/picker-light.png")
        render(ToolPickerView(viewModel: picker), to: "\(dir)/picker-dark.png", dark: true)

        for (name, window) in [("welcome", AppCoordinator.shared.debugWelcomeWindow()),
                               ("settings", AppCoordinator.shared.debugSettingsWindow())] {
            try? await Task.sleep(for: .milliseconds(800))
            if let view = window.contentView { save(view, to: "\(dir)/\(name).png") }
        }
        DebugLog.log("snapshots saved to \(dir)")
    }

    private static func findTextArea(in element: AXUIElement, depth: Int) -> AXUIElement? {
        guard depth < 40 else { return nil }
        var role: CFTypeRef?
        AXUIElementCopyAttributeValue(element, kAXRoleAttribute as CFString, &role)
        if role as? String == kAXTextAreaRole { return element }
        var children: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &children) == .success,
              let list = children as? [AXUIElement] else { return nil }
        for child in list {
            if let found = findTextArea(in: child, depth: depth + 1) { return found }
        }
        return nil
    }

    @MainActor
    private static func render<V: View>(_ view: V, to path: String, dark: Bool = false) {
        let host = NSHostingView(rootView: view)
        host.frame = CGRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        window.backgroundColor = dark ? .darkGray : .white
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        save(host, to: path)
    }

    @MainActor
    private static func save(_ view: NSView, to path: String) {
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: URL(fileURLWithPath: path))
    }
    #endif
}
