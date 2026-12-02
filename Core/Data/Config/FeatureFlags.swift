//
//  FeatureFlags.swift
//  AiWriter — Core/Data/Config
//
//  Switches for features that are still being built. They are set at build
//  time on purpose: App Review must see every feature a release build can
//  show, so nothing here is turned on remotely.
//

import Foundation

enum FeatureFlags {

    /// "Use your own AI key" (Settings ▸ Your own AI key): Gemini, ChatGPT or
    /// both, and the $0.99 Own Key plan that sells it. On in every build now
    /// that the plan is on sale. Turning it off hides the screen and ignores
    /// saved keys.
    static let ownAPIKey = true
}
