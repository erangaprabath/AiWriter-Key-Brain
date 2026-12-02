//
//  AppGroup.swift
//  AiWriter — Core/Data/Settings
//
//  Shared App Group identifier. The container app and the keyboard extension
//  both belong to this group so they can read/write the same settings.
//
//  NOTE: this identifier must match the App Group capability enabled on BOTH
//  targets' entitlements. If you rename it, update both .entitlements files.
//

import Foundation

enum AppGroup {
    static let identifier = "group.com.BigDream.AiWriter"

    /// Shared defaults visible to both app and keyboard. Falls back to
    /// `.standard` if the group is unavailable (e.g. entitlement missing),
    /// so the app still runs during early development.
    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }
}
