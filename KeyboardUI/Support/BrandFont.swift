//
//  BrandFont.swift
//  KeyboardUI (shared)
//
//  The "Key Brain" wordmark's font: Space Grotesk Bold (SIL Open Font
//  License, see Fonts/SpaceGrotesk-OFL.txt). It's registered at run time, so
//  the app, the keyboard extension, the Mac app and the command-line
//  renderers (run from the project folder) all need no Info.plist entry.
//  Android uses the same TTF.
//

import SwiftUI
import CoreText

enum BrandFont {
    static let postScriptName = "SpaceGrotesk-Bold"
    private static let fileName = "SpaceGrotesk-Bold"

    /// The wordmark font at this size; the system font if the TTF is missing.
    /// Fixed size by default (the keyboard has no room to grow); pass a text
    /// style to make it follow the user's text size, as the app does.
    static func wordmark(size: CGFloat, relativeTo style: Font.TextStyle? = nil) -> Font {
        guard isRegistered else { return .system(size: size, weight: .bold) }
        if let style { return .custom(postScriptName, size: size, relativeTo: style) }
        return .custom(postScriptName, fixedSize: size)
    }

    /// Slightly tighter letters, as the wordmark is set.
    static func tracking(size: CGFloat) -> CGFloat { -size * 0.02 }

    private static let isRegistered: Bool = {
        let url = Bundle.main.url(forResource: fileName, withExtension: "ttf")
            ?? URL(fileURLWithPath: "KeyboardUI/Fonts/\(fileName).ttf")
        guard FileManager.default.fileExists(atPath: url.path) else { return false }
        var error: Unmanaged<CFError>?
        if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) { return true }
        // Already registered (for example by an earlier call) counts as success.
        return CTFontCreateWithName(postScriptName as CFString, 12, nil).postScriptName == postScriptName
    }()
}

private extension CTFont {
    var postScriptName: String { CTFontCopyPostScriptName(self) as String }
}
