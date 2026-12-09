//
//  ProgressStyle.swift
//  KeyBrainMac — Services
//
//  Where Key Brain shows "working…" and Undo: a Dynamic Island that grows
//  out of the notch (top centre on screens without one), or a small bubble
//  next to the text cursor.
//

import Foundation

enum ProgressStyle: String, CaseIterable, Identifiable {
    case island
    case cursor

    var id: String { rawValue }

    var title: String {
        switch self {
        case .island: return "Dynamic Island"
        case .cursor: return "Next to the cursor"
        }
    }

    var detail: String {
        switch self {
        case .island: return "Grows out of the notch at the top of the screen."
        case .cursor: return "A small bubble right where you're typing."
        }
    }

    private static let key = "mac.progressStyle"

    static var current: ProgressStyle {
        get { UserDefaults.standard.string(forKey: key).flatMap(ProgressStyle.init(rawValue:)) ?? .island }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}
