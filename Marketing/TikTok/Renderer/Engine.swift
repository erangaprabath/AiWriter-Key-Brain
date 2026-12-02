//
//  Engine.swift
//  Key Brain — TikTok renderer (macOS command-line tool, not part of the app)
//
//  Draws each frame with SwiftUI and writes a 1080×1920, 30 fps H.264 MP4
//  with AVFoundation. An episode is a list of scenes; each scene is a SwiftUI
//  view drawn from its own local time in seconds, so every animation is a
//  plain function of time.
//

import SwiftUI
import AVFoundation
import AppKit

// MARK: - Canvas

enum Canvas {
    static let width: CGFloat = 1080
    static let height: CGFloat = 1920
    static let fps: Int32 = 30

    /// TikTok covers the bottom (caption, sound) and the right edge (like,
    /// comment, share). Keep words inside this area.
    static let safe = CGRect(x: 64, y: 200, width: 1080 - 64 - 170, height: 1920 - 200 - 500)
}

// MARK: - Scenes

struct Scene {
    let duration: Double
    let content: (Double) -> AnyView

    init<V: View>(_ duration: Double, @ViewBuilder _ content: @escaping (Double) -> V) {
        self.duration = duration
        self.content = { AnyView(content($0)) }
    }
}

struct Episode {
    let name: String
    let scenes: [Scene]

    var duration: Double { scenes.reduce(0) { $0 + $1.duration } }

    /// The scene playing at `time`, and the time inside it.
    func scene(at time: Double) -> (Scene, Double) {
        var start = 0.0
        for scene in scenes {
            if time < start + scene.duration { return (scene, time - start) }
            start += scene.duration
        }
        let last = scenes[scenes.count - 1]
        return (last, last.duration)
    }

    func frame(at time: Double) -> some View {
        let (scene, local) = scene(at: time)
        return scene.content(local)
            .frame(width: Canvas.width, height: Canvas.height)
            .clipped()
            .environment(\.colorScheme, .dark)
    }
}

// MARK: - Timing helpers

func clamp(_ x: Double, _ lo: Double = 0, _ hi: Double = 1) -> Double { min(max(x, lo), hi) }

/// 0 → 1 over `duration` seconds starting at `start`.
func progress(_ t: Double, _ start: Double, _ duration: Double) -> Double {
    clamp((t - start) / duration)
}

func easeOut(_ x: Double) -> Double { 1 - pow(1 - x, 3) }
func easeIn(_ x: Double) -> Double { x * x * x }
func easeInOut(_ x: Double) -> Double { x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2 }

/// Pops past 1 and settles (for things appearing).
func backOut(_ x: Double) -> Double {
    let c1 = 1.70158, c3 = c1 + 1
    return 1 + c3 * pow(x - 1, 3) + c1 * pow(x - 1, 2)
}

/// A short left-right shake that dies out.
func shake(_ t: Double, start: Double, duration: Double = 0.4, amount: Double = 14) -> Double {
    let p = progress(t, start, duration)
    guard p > 0, p < 1 else { return 0 }
    return sin(p * .pi * 8) * amount * (1 - p)
}

/// Fade out over the last `length` seconds of a scene.
func exitFade(_ t: Double, sceneDuration: Double, length: Double = 0.3) -> Double {
    1 - progress(t, sceneDuration - length, length)
}

/// The first characters of `text` typed so far (one per `1/speed` seconds).
func typed(_ text: String, _ t: Double, start: Double, speed: Double) -> String {
    let count = Int(max(0, (t - start) * speed))
    return String(text.prefix(count))
}

// MARK: - Writing frames

@MainActor
func renderImage<V: View>(_ view: V) -> CGImage? {
    let renderer = ImageRenderer(content: view)
    renderer.scale = 1
    renderer.isOpaque = true
    return renderer.cgImage
}

@MainActor
func writePNG(_ image: CGImage, to url: URL) throws {
    let rep = NSBitmapImageRep(cgImage: image)
    try rep.representation(using: .png, properties: [:])!.write(to: url)
}

@MainActor
func renderVideo(_ episode: Episode, to url: URL) throws {
    try? FileManager.default.removeItem(at: url)
    let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
    let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
        AVVideoCodecKey: AVVideoCodecType.h264,
        AVVideoWidthKey: Int(Canvas.width),
        AVVideoHeightKey: Int(Canvas.height),
        AVVideoCompressionPropertiesKey: [
            AVVideoAverageBitRateKey: 12_000_000,
            AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            AVVideoExpectedSourceFrameRateKey: Canvas.fps
        ]
    ])
    input.expectsMediaDataInRealTime = false
    let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
        kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
        kCVPixelBufferWidthKey as String: Int(Canvas.width),
        kCVPixelBufferHeightKey as String: Int(Canvas.height)
    ])
    writer.add(input)
    guard writer.startWriting() else { throw writer.error ?? NSError(domain: "render", code: 1) }
    writer.startSession(atSourceTime: .zero)

    let frames = Int((episode.duration * Double(Canvas.fps)).rounded())
    for index in 0..<frames {
        let time = Double(index) / Double(Canvas.fps)
        guard let image = renderImage(episode.frame(at: time)) else { throw NSError(domain: "render", code: 2) }
        while !input.isReadyForMoreMediaData { Thread.sleep(forTimeInterval: 0.005) }
        guard let pool = adaptor.pixelBufferPool else { throw NSError(domain: "render", code: 3) }
        var buffer: CVPixelBuffer?
        CVPixelBufferPoolCreatePixelBuffer(nil, pool, &buffer)
        guard let buffer else { throw NSError(domain: "render", code: 4) }
        CVPixelBufferLockBaseAddress(buffer, [])
        let context = CGContext(
            data: CVPixelBufferGetBaseAddress(buffer),
            width: Int(Canvas.width), height: Int(Canvas.height), bitsPerComponent: 8,
            bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        )!
        context.draw(image, in: CGRect(x: 0, y: 0, width: Canvas.width, height: Canvas.height))
        CVPixelBufferUnlockBaseAddress(buffer, [])
        adaptor.append(buffer, withPresentationTime: CMTime(value: CMTimeValue(index), timescale: Canvas.fps))
        if index % 90 == 0 { print("  frame \(index)/\(frames)") }
    }
    input.markAsFinished()
    let done = DispatchSemaphore(value: 0)
    writer.finishWriting { done.signal() }
    while done.wait(timeout: .now()) == .timedOut { RunLoop.current.run(until: Date().addingTimeInterval(0.01)) }
    if writer.status != .completed { throw writer.error ?? NSError(domain: "render", code: 5) }
}
