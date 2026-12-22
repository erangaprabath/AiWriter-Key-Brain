//
//  DiagnosticsLog.swift
//  AiWriter — Core/Data/Diagnostics
//
//  The last few technical problems in the app or the keyboard (crashes, hangs,
//  iOS ending the keyboard for using too much memory, memory warnings), kept so
//  "Contact support" can include them. Only what went wrong and where: never
//  the user's text, keys or anything they typed.
//
//  Stored in the App Group, so the app can read what the keyboard recorded.
//  Without Full Access the keyboard can't reach the App Group; its entries then
//  stay in the keyboard's own storage and the app doesn't see them.
//

import Foundation

nonisolated struct DiagnosticEvent: Codable, Equatable, Sendable {
    enum Kind: String, Codable, Sendable {
        case crash
        case hang
        /// iOS ended the process (memory limit, watchdog, abnormal exit).
        case terminated
        case memoryWarning
        case cpu
        case diskWrites
        /// A daily MetricKit summary (peak memory, exit counts).
        case daily
    }

    let date: Date
    let kind: Kind
    /// "App" or "Keyboard".
    let place: String
    /// One line, e.g. "EXC_CRASH signal 9" or "peak 48 MB · 2 memory-limit exits".
    let summary: String
}

nonisolated enum DiagnosticsLog {

    private static let key = "support.diagnostics"
    static let maxEvents = 12

    static var place: String {
        Bundle.main.bundlePath.hasSuffix(".appex") ? "Keyboard" : "App"
    }

    static func record(_ kind: DiagnosticEvent.Kind, _ summary: String, date: Date = Date()) {
        let event = DiagnosticEvent(date: date, kind: kind, place: place,
                                    summary: String(summary.prefix(300)))
        lock.lock(); defer { lock.unlock() }
        var events = load()
        events.append(event)
        events.sort { $0.date > $1.date }
        save(Array(events.prefix(maxEvents)))
    }

    /// Newest first.
    static var recent: [DiagnosticEvent] {
        lock.lock(); defer { lock.unlock() }
        return load()
    }

    /// Records a memory warning with how much memory the process is using.
    static func recordMemoryWarning() {
        var text = "Memory warning"
        if let used = MemoryFootprint.currentMB { text += " at \(used) MB" }
        record(.memoryWarning, text)
    }

    // MARK: - Storage

    private static let lock = NSLock()

    private static func load() -> [DiagnosticEvent] {
        guard let data = AppGroup.defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([DiagnosticEvent].self, from: data)) ?? []
    }

    private static func save(_ events: [DiagnosticEvent]) {
        AppGroup.defaults.set(try? JSONEncoder().encode(events), forKey: key)
    }
}

/// How much memory this process uses, as iOS counts it for its limits.
nonisolated enum MemoryFootprint {
    static var currentMB: Int? {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        return Int(info.phys_footprint / 1_048_576)
    }
}
