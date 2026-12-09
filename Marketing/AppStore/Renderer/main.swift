//
//  main.swift
//  Key Brain — App Store screenshot renderer
//
//  Build (from the project folder). BrandLogo.swift ends in a #Preview block,
//  which swiftc can't build outside Xcode, so compile a copy without it:
//    awk '/^#Preview/{exit} {print}' KeyboardUI/BrandLogo.swift > /tmp/BrandLogo.swift
//    xcrun swiftc -O -o /tmp/appstore-render \
//      Marketing/AppStore/Renderer/*.swift \
//      Marketing/TikTok/Renderer/Engine.swift Marketing/TikTok/Renderer/Components.swift \
//      KeyboardUI/Support/BrandColors.swift KeyboardUI/Theme.swift /tmp/BrandLogo.swift
//
//  Use:
//    /tmp/appstore-render <out-folder> [width height]
//        Draws all 10 screenshots (run from the project folder: the real app
//        screens are read from Marketing/AppStore/Assets). Default 1320 × 2868 (iPhone 6.9");
//        pass 1179 2556 for iPhone 6.3".
//    /tmp/appstore-render resize <width> <height> <out-folder> <image.png>…
//        Scales existing screenshots to another size (fill, centred crop).
//
//  Output is opaque (RGB, no alpha): App Store Connect rejects alpha.
//

import SwiftUI
import AppKit
import ImageIO

@MainActor
let screens: [(String, AnyView)] = [
    ("01-your-language-to-english", AnyView(HeroPoster())),
    ("02-languages-to-english", AnyView(LanguagesPoster())),
    ("03-one-tap", AnyView(OneTapPoster())),
    ("04-reply-suggestions", AnyView(RepliesPoster())),
    ("05-own-ai-key", AnyView(OwnKeyPoster())),
    ("06-switch-ai", AnyView(SwitchAIPoster())),
    ("07-tones", AnyView(TonesPoster())),
    ("08-tools", AnyView(ToolsPoster())),
    ("09-humanize", AnyView(HumanizePoster())),
    ("10-setup", AnyView(SetupPoster()))
]

/// Draws `image` to fill `width` × `height` (centred, cropping any overflow)
/// without alpha, then saves it as PNG.
func writeOpaque(_ image: CGImage, width: Int, height: Int, to url: URL) throws {
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    guard let context = CGContext(data: nil, width: width, height: height,
                                  bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                  bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return }
    context.interpolationQuality = .high
    let scale = max(CGFloat(width) / CGFloat(image.width), CGFloat(height) / CGFloat(image.height))
    let drawn = CGSize(width: CGFloat(image.width) * scale, height: CGFloat(image.height) * scale)
    context.draw(image, in: CGRect(x: (CGFloat(width) - drawn.width) / 2,
                                   y: (CGFloat(height) - drawn.height) / 2,
                                   width: drawn.width, height: drawn.height))
    // Written with NSBitmapImageRep: plain RGB PNG with a 72 dpi pHYs chunk
    // and no EXIF, the same format App Store Connect accepted before.
    guard let flat = context.makeImage(),
          let data = NSBitmapImageRep(cgImage: flat).representation(using: .png, properties: [:])
    else { return }
    try data.write(to: url)
}

MainActor.assumeIsolated {
    let args = CommandLine.arguments
    do {
        if args.count >= 5, args[1] == "resize", let width = Int(args[2]), let height = Int(args[3]) {
            let folder = URL(fileURLWithPath: args[4])
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for path in args.dropFirst(5) {
                let input = URL(fileURLWithPath: path)
                guard let source = CGImageSourceCreateWithURL(input as CFURL, nil),
                      let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
                    print("Could not read \(path)")
                    continue
                }
                let output = folder.appendingPathComponent(input.deletingPathExtension().lastPathComponent + ".png")
                try writeOpaque(image, width: width, height: height, to: output)
                print("Wrote \(output.lastPathComponent) (\(width)×\(height))")
            }
            return
        }

        if args.count >= 3, args[1] == "feature" {
            try FeatureArtExport.run(folder: URL(fileURLWithPath: args[2]))
            return
        }

        guard args.count >= 2 else {
            print("usage: appstore-render <out-folder> [width height] | resize <width> <height> <out-folder> <files…>")
            exit(1)
        }
        let folder = URL(fileURLWithPath: args[1])
        let width = args.count >= 4 ? Int(args[2]) ?? Int(Shot.width) : Int(Shot.width)
        let height = args.count >= 4 ? Int(args[3]) ?? Int(Shot.height) : Int(Shot.height)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        // Draw the vectors at the target size so text stays sharp.
        let scale = max(CGFloat(width) / Shot.width, CGFloat(height) / Shot.height)
        for (name, view) in screens {
            // Arabic reads right to left: the posters mirror like the app does.
            let rtl = PosterLanguage.code == "ar"
            let renderer = ImageRenderer(content: view
                .frame(width: Shot.width, height: Shot.height)
                .environment(\.colorScheme, .light)
                .environment(\.layoutDirection, rtl ? .rightToLeft : .leftToRight)
                .environment(\.locale, Locale(identifier: PosterLanguage.code)))
            renderer.scale = scale
            renderer.isOpaque = true
            guard let image = renderer.cgImage else {
                print("Could not render \(name)")
                continue
            }
            try writeOpaque(image, width: width, height: height,
                            to: folder.appendingPathComponent("\(name).png"))
            print("Wrote \(name) (\(width)×\(height))")
        }
    } catch {
        print("Failed: \(error)")
        exit(1)
    }
}
