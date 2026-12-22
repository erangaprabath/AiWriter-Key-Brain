//
//  main.swift
//  Key Brain — TikTok renderer
//
//  Build (from the project folder):
//    xcrun swiftc -O -o /tmp/tiktok-render \
//      Marketing/TikTok/Renderer/*.swift \
//      KeyboardUI/Support/BrandColors.swift KeyboardUI/Theme.swift KeyboardUI/BrandLogo.swift
//
//  Use:
//    /tmp/tiktok-render video   <episode> <out.mp4>
//    /tmp/tiktok-render preview <episode> <out-folder> 1.0 4.5 …   (PNG stills at those seconds)
//    /tmp/tiktok-render cover   <episode> <out.png> <seconds>
//    /tmp/tiktok-render slides  boss-en <out-folder>                (photo slideshow PNGs; also quiz-en, charged-en, mistakes-en …)
//

import Foundation
import SwiftUI

let episodes: [String: Episode] = [
    "1": Episode01.episode,
    "2": Episode02.episode
].merging(Episode11.all) { first, _ in first }   // "11", "11-ja", "11-es", "11-fr", "11-ar"

MainActor.assumeIsolated {
    let args = CommandLine.arguments
    // Photo slideshows: render slides <id> <folder>
    if args.count >= 4, args[1] == "slides" {
        let sources: [(String) -> [AnyView]?] = [
            Slides.slides(for:), SlidesQuiz.slides(for:), SlidesPain.slides(for:), SlidesPhoto.slides(for:),
            SlidesStuck.slides(for:), SlidesTrust.slides(for:), SlidesTalk.slides(for:), SlidesTone.slides(for:),
            SlidesGrammar.slides(for:), SlidesNeeds.slides(for:), SlidesFresh.slides(for:)
        ]
        guard let slides = sources.lazy.compactMap({ $0(args[2]) }).first else { print("unknown slideshow \(args[2])"); exit(1) }
        let folder = URL(fileURLWithPath: args[3])
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (index, slide) in slides.enumerated() {
                guard let image = renderImage(slide.frame(width: Canvas.width, height: Canvas.height)) else { continue }
                try writePNG(image, to: folder.appendingPathComponent(String(format: "%02d.png", index + 1)))
            }
            print("Wrote \(slides.count) slides to \(folder.path)")
            exit(0)
        } catch { print("Failed: \(error)"); exit(1) }
    }
    guard args.count >= 4, let episode = episodes[args[2]] else {
        print("usage: render video|preview|cover <episode> <out> [seconds…]")
        exit(1)
    }
    do {
        switch args[1] {
        case "video":
            print("Rendering \(episode.name) (\(episode.duration) s)…")
            try renderVideo(episode, to: URL(fileURLWithPath: args[3]))
            print("Wrote \(args[3])")
        case "preview":
            let folder = URL(fileURLWithPath: args[3])
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for value in args.dropFirst(4) {
                let seconds = Double(value)!
                guard let image = renderImage(episode.frame(at: seconds)) else { continue }
                try writePNG(image, to: folder.appendingPathComponent("t\(value).png"))
            }
            print("Wrote previews to \(folder.path)")
        case "cover":
            let seconds = Double(args.count > 4 ? args[4] : "2.5")!
            guard let image = renderImage(episode.frame(at: seconds)) else { exit(2) }
            try writePNG(image, to: URL(fileURLWithPath: args[3]))
            print("Wrote \(args[3])")
        default:
            print("unknown command \(args[1])")
            exit(1)
        }
    } catch {
        print("Failed: \(error)")
        exit(1)
    }
}
