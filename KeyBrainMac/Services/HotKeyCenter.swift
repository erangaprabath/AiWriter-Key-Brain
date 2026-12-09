//
//  HotKeyCenter.swift
//  KeyBrainMac — Services
//
//  Global shortcuts with Carbon's RegisterEventHotKey: works in every app,
//  needs no permission, and the key press doesn't reach the focused app.
//

import Carbon.HIToolbox

final class HotKeyCenter {

    static let shared = HotKeyCenter()

    private static let signature: OSType = 0x4B42_524E // "KBRN"

    private var refs: [ShortcutAction: EventHotKeyRef] = [:]
    private var handlers: [UInt32: () -> Void] = [:]
    private var eventHandler: EventHandlerRef?

    private init() {}

    /// Registers `shortcut` for `action`, replacing its earlier one.
    /// False when macOS refused it (already taken by this or another app).
    @discardableResult
    func register(_ shortcut: Shortcut, for action: ShortcutAction, handler: @escaping () -> Void) -> Bool {
        installHandlerIfNeeded()
        unregister(action)
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: Self.signature, id: action.hotKeyID)
        let status = RegisterEventHotKey(shortcut.keyCode, shortcut.carbonModifiers, id,
                                         GetApplicationEventTarget(), 0, &ref)
        guard status == noErr, let ref else { return false }
        refs[action] = ref
        handlers[action.hotKeyID] = handler
        return true
    }

    func unregister(_ action: ShortcutAction) {
        if let ref = refs.removeValue(forKey: action) { UnregisterEventHotKey(ref) }
        handlers[action.hotKeyID] = nil
    }

    func unregisterAll() {
        ShortcutAction.allCases.forEach(unregister)
    }

    fileprivate func fire(_ id: UInt32) {
        handlers[id]?()
    }

    private func installHandlerIfNeeded() {
        guard eventHandler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), hotKeyPressed, 1, &spec, nil, &eventHandler)
    }
}

/// Carbon calls this on the main thread when a registered shortcut is pressed.
private nonisolated func hotKeyPressed(_ next: EventHandlerCallRef?, _ event: EventRef?,
                                       _ userData: UnsafeMutableRawPointer?) -> OSStatus {
    var id = EventHotKeyID()
    let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                   nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
    guard status == noErr else { return status }
    let number = id.id
    Task { @MainActor in HotKeyCenter.shared.fire(number) }
    return noErr
}
