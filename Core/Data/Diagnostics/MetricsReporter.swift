//
//  MetricsReporter.swift
//  AiWriter — Core/Data/Diagnostics
//
//  Listens to Apple's MetricKit in the app and in the keyboard. iOS collects
//  crash, hang and memory reports on the device and hands them over about once
//  a day (crash reports arrive the next time the process starts). Nothing is
//  sent anywhere: each report is shortened to one line in DiagnosticsLog, which
//  the user sees in the "Contact support" email before sending it.
//
//  Call `MetricsReporter.start()` once at launch in each target.
//

import Foundation
#if canImport(MetricKit) && os(iOS)
import MetricKit
#endif

nonisolated final class MetricsReporter: NSObject, @unchecked Sendable {

    static let shared = MetricsReporter()
    private var started = false
    private let lock = NSLock()

    static func start() { shared.startOnce() }

    private func startOnce() {
        lock.lock(); defer { lock.unlock() }
        guard !started else { return }
        started = true
        #if canImport(MetricKit) && os(iOS)
        MXMetricManager.shared.add(self)
        // Reports iOS delivered while we weren't listening.
        handle(MXMetricManager.shared.pastDiagnosticPayloads)
        #endif
    }
}

#if canImport(MetricKit) && os(iOS)
extension MetricsReporter: MXMetricManagerSubscriber {

    func didReceive(_ payloads: [MXMetricPayload]) {
        for payload in payloads { record(payload) }
    }

    func didReceive(_ payloads: [MXDiagnosticPayload]) {
        handle(payloads)
    }

    private func handle(_ payloads: [MXDiagnosticPayload]) {
        for payload in payloads {
            let date = payload.timeStampEnd
            for crash in payload.crashDiagnostics ?? [] {
                DiagnosticsLog.record(.crash, Self.summary(of: crash), date: date)
            }
            for hang in payload.hangDiagnostics ?? [] {
                let seconds = hang.hangDuration.converted(to: .seconds).value
                DiagnosticsLog.record(.hang, "Hang \(String(format: "%.1f", seconds)) s · \(Self.version(hang))", date: date)
            }
            for cpu in payload.cpuExceptionDiagnostics ?? [] {
                let seconds = cpu.totalCPUTime.converted(to: .seconds).value
                DiagnosticsLog.record(.cpu, "CPU \(Int(seconds)) s · \(Self.version(cpu))", date: date)
            }
            for disk in payload.diskWriteExceptionDiagnostics ?? [] {
                let mb = disk.totalWritesCaused.converted(to: .megabytes).value
                DiagnosticsLog.record(.diskWrites, "Disk writes \(Int(mb)) MB · \(Self.version(disk))", date: date)
            }
        }
    }

    /// One line per day: peak memory and how often iOS ended the process.
    private func record(_ payload: MXMetricPayload) {
        var parts: [String] = []
        if let peak = payload.memoryMetrics?.peakMemoryUsage {
            parts.append("peak \(Int(peak.converted(to: .megabytes).value)) MB")
        }
        var exits = 0
        if let foreground = payload.applicationExitMetrics?.foregroundExitData {
            let memory = foreground.cumulativeMemoryResourceLimitExitCount
            let watchdog = foreground.cumulativeAppWatchdogExitCount
            let abnormal = foreground.cumulativeAbnormalExitCount
            let badAccess = foreground.cumulativeBadAccessExitCount
            let illegal = foreground.cumulativeIllegalInstructionExitCount
            exits = memory + watchdog + abnormal + badAccess + illegal
            if memory > 0 { parts.append("\(memory) memory-limit exits") }
            if watchdog > 0 { parts.append("\(watchdog) watchdog exits") }
            if abnormal + badAccess + illegal > 0 { parts.append("\(abnormal + badAccess + illegal) crash exits") }
        }
        if let hangs = payload.applicationResponsivenessMetrics?.histogrammedApplicationHangTime,
           hangs.totalBucketCount > 0 {
            parts.append("\(hangs.totalBucketCount) hangs")
        }
        guard !parts.isEmpty else { return }
        let text = "Day \(payload.latestApplicationVersion): " + parts.joined(separator: " · ")
        DiagnosticsLog.record(exits > 0 ? .terminated : .daily, text, date: payload.timeStampEnd)
    }

    private static func summary(of crash: MXCrashDiagnostic) -> String {
        var parts = ["Crash"]
        if let type = crash.exceptionType { parts.append("exception \(type)") }
        if let code = crash.exceptionCode { parts.append("code \(code)") }
        if let signal = crash.signal { parts.append("signal \(signal)") }
        if let reason = crash.terminationReason, !reason.isEmpty { parts.append(String(reason.prefix(120))) }
        if let frame = topFrame(crash) { parts.append("at \(frame)") }
        parts.append(version(crash))
        return parts.joined(separator: " · ")
    }

    private static func version(_ diagnostic: MXDiagnostic) -> String {
        "v\(diagnostic.metaData.applicationBuildVersion)"
    }

    /// The first frame in our own code (binary name + offset), if any.
    private static func topFrame(_ crash: MXCrashDiagnostic) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: crash.callStackTree.jsonRepresentation()) as? [String: Any],
              let stacks = json["callStacks"] as? [[String: Any]] else { return nil }
        let crashed = stacks.first { ($0["threadAttributed"] as? Bool) == true } ?? stacks.first
        var frame = (crashed?["callStackRootFrames"] as? [[String: Any]])?.first
        var fallback: String?
        while let current = frame {
            let binary = current["binaryName"] as? String ?? "?"
            let offset = current["offsetIntoBinaryTextSegment"] as? Int ?? 0
            let text = "\(binary)+\(offset)"
            if fallback == nil { fallback = text }
            if binary.hasPrefix("AiWriter") { return text }
            frame = (current["subFrames"] as? [[String: Any]])?.first
        }
        return fallback
    }
}
#endif
