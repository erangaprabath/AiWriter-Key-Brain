//
//  FeatureArt.swift
//  Key Brain — App Store featuring artwork
//
//  Follows Apple's App Store Promotional Asset Guidelines:
//  • Product Page header: 3840 × 1646 (as App Store Connect asks), may include the app's logo.
//  • Universal: 5244 × 2950, no logos or copy of any kind.
//  • No devices (no iPhone frames or silhouettes), no taglines, prices,
//    URLs or third-party trademarks; one focal point in the centre safe
//    area; background fills the whole canvas edge to edge.
//
//  The art: keys with letters from many scripts flow in from the left and
//  turn into English on the right — a messy chat bubble becomes a clean one.
//  Rendered as a flat PNG and as separate layers (background, art, logo) for
//  Apple's layered Photoshop template.
//
//  Use:  appstore-render feature <out-folder>
//

import SwiftUI
import AppKit

enum FeatureLayer { case all, background, art, logo }

struct FeatureArt: View {
    let width: CGFloat
    let height: CGFloat
    var showsLogo: Bool
    var layer: FeatureLayer = .all

    private var showsBackground: Bool { layer == .all || layer == .background }
    private var showsArt: Bool { layer == .all || layer == .art }
    private var showsLogoLayer: Bool { showsLogo && (layer == .all || layer == .logo) }

    /// The art is laid out on a band across the middle: the whole 4:1 header,
    /// or most of the taller Universal canvas (which Apple crops per device).
    private var band: CGFloat { height <= width / 4 ? height : height * 0.6 }
    private var unit: CGFloat { band / 1080 }
    private var midY: CGFloat { height / 2 }

    /// Scripts people type in, flowing toward English.
    private let scripts: [(String, CGFloat, CGFloat, Double, CGFloat)] = [
        // glyph, x (fraction of width), y offset (in band units), angle, size
        ("අ", 0.06, -250, -12, 150), ("த", 0.13, 170, 10, 170), ("ह", 0.20, -120, -6, 190),
        ("ع", 0.26, 230, 8, 160), ("あ", 0.31, -300, 12, 150), ("অ", 0.36, 60, -9, 175),
        ("ന", 0.105, 330, 6, 120), ("ক", 0.24, -330, -10, 120),
    ]
    private let english: [(String, CGFloat, CGFloat, Double, CGFloat)] = [
        ("A", 0.64, -60, 6, 200), ("B", 0.70, 250, -8, 165), ("C", 0.76, -280, 10, 150),
        ("D", 0.83, 110, -6, 175), ("E", 0.90, -170, 8, 150), ("F", 0.95, 300, -10, 120),
    ]

    var body: some View {
        ZStack {
            if showsBackground { background }
            if showsArt { art }
            if showsLogoLayer { logo }
        }
        .frame(width: width, height: height)
        .clipped()
    }

    // MARK: Background: deep ink to brand violet, soft glows, sparkles

    private var background: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x0E0B1A), Color(hex: 0x241A5C), Color(hex: 0x3A22C9),
                                    Color(hex: 0x241A5C), Color(hex: 0x0E0B1A)],
                           startPoint: .leading, endPoint: .trailing)
            RadialGradient(colors: [Color(hex: 0x8B6BFF, alpha: 0.55), .clear], center: .center,
                           startRadius: 0, endRadius: band * 1.1)
            RadialGradient(colors: [Color(hex: 0xC026D3, alpha: 0.18), .clear],
                           center: UnitPoint(x: 0.2, y: 0.8), startRadius: 0, endRadius: band * 1.4)
            RadialGradient(colors: [Color(hex: 0x22D3EE, alpha: 0.14), .clear],
                           center: UnitPoint(x: 0.82, y: 0.2), startRadius: 0, endRadius: band * 1.3)
            // Tiny sparkles across the whole canvas.
            ForEach(0..<44, id: \.self) { i in
                let x = CGFloat((i * 397) % 1000) / 1000 * width
                let y = CGFloat((i * 613) % 1000) / 1000 * height
                let s = CGFloat(10 + (i * 7) % 22) * unit
                SparkleShape()
                    .fill(Color.white.opacity(0.18 + Double((i * 13) % 30) / 100))
                    .frame(width: s, height: s)
                    .position(x: x, y: y)
            }
        }
    }

    // MARK: Art: script keys → English keys, bubbles, a flowing path

    private var art: some View {
        ZStack {
            flow
            ForEach(Array(scripts.enumerated()), id: \.offset) { _, k in
                FeatureKey(glyph: k.0, size: k.4 * unit, face: Color.white.opacity(0.95), ink: Color(hex: 0x241A5C))
                    .rotationEffect(.degrees(k.3))
                    .position(x: k.1 * width, y: midY + k.2 * unit)
            }
            ForEach(Array(english.enumerated()), id: \.offset) { _, k in
                FeatureKey(glyph: k.0, size: k.4 * unit, face: Color(hex: 0xFFE066), ink: Color(hex: 0x241A5C))
                    .rotationEffect(.degrees(k.3))
                    .position(x: k.1 * width, y: midY + k.2 * unit)
            }
            // Before: a bubble of tangled lines. After: neat lines and a check.
            FeatureBubble(messy: true, unit: unit)
                .position(x: width * 0.385, y: midY + 300 * unit)
            FeatureBubble(messy: false, unit: unit)
                .position(x: width * 0.615, y: midY + 300 * unit)
            // Universal art: the Key Brain mark, glowing, is the focal point.
            if !showsLogo {
                ZStack {
                    Circle().fill(Color(hex: 0x8B6BFF, alpha: 0.45)).frame(width: 520 * unit, height: 520 * unit).blur(radius: 70 * unit)
                    // The Key Brain mark as the focal point (owner's choice; Apple's
                    // Universal guidelines ask for no logos, so they may crop or decline it).
                    BrandMark(size: 330 * unit)
                    SparkleShape().fill(Color(hex: 0xFFE066)).frame(width: 110 * unit, height: 110 * unit)
                        .offset(x: 190 * unit, y: -190 * unit)
                    SparkleShape().fill(.white).frame(width: 60 * unit, height: 60 * unit)
                        .offset(x: -200 * unit, y: 170 * unit)
                }
                .position(x: width / 2, y: midY - 40 * unit)
            }
        }
    }

    /// A soft ribbon of light from the scripts to English, through the centre.
    private var flow: some View {
        Path { p in
            p.move(to: CGPoint(x: width * 0.02, y: midY + 120 * unit))
            p.addCurve(to: CGPoint(x: width * 0.98, y: midY - 60 * unit),
                       control1: CGPoint(x: width * 0.35, y: midY - 420 * unit),
                       control2: CGPoint(x: width * 0.65, y: midY + 360 * unit))
        }
        .stroke(LinearGradient(colors: [Color.white.opacity(0.0), Color.white.opacity(0.35),
                                        Color(hex: 0xFFE066, alpha: 0.6), Color(hex: 0xFFE066, alpha: 0.0)],
                               startPoint: .leading, endPoint: .trailing),
                style: StrokeStyle(lineWidth: 26 * unit, lineCap: .round))
        .blur(radius: 6 * unit)
    }

    // MARK: Logo (product page header only; localized logos are allowed there)

    private var logo: some View {
        ZStack {
            Circle().fill(Color(hex: 0x8B6BFF, alpha: 0.35)).frame(width: 760 * unit, height: 520 * unit).blur(radius: 90 * unit)
            VStack(spacing: 34 * unit) {
                BrandMark(size: 260 * unit)
                Text(verbatim: "Key Brain")
                    .font(.system(size: 150 * unit, weight: .heavy))
                    .fontWidth(.expanded)
                    .foregroundStyle(.white)
            }
        }
        .position(x: width / 2, y: midY - 40 * unit)
    }
}

/// A rounded keycap with a lip, like the app's keys.
private struct FeatureKey: View {
    let glyph: String
    let size: CGFloat
    let face: Color
    let ink: Color

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
        Text(verbatim: glyph)
            .font(.system(size: size * 0.52, weight: .bold, design: .rounded))
            .foregroundStyle(ink)
            .frame(width: size, height: size)
            .background(shape.fill(face))
            .background(shape.fill(Color.black.opacity(0.28)).offset(y: size * 0.07))
            .compositingGroup()
            .shadow(color: .black.opacity(0.35), radius: size * 0.16, y: size * 0.1)
    }
}

/// A chat bubble drawn with lines, not words: tangled (before) or neat with a check (after).
private struct FeatureBubble: View {
    let messy: Bool
    let unit: CGFloat

    var body: some View {
        let w = 430 * unit, h = 230 * unit
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 70 * unit, style: .continuous)
                .fill(messy ? Color.white.opacity(0.92) : Color(hex: 0x6D4AFF))
                .frame(width: w, height: h)
            if messy {
                Path { p in
                    for row in 0..<3 {
                        let y = (62 + CGFloat(row) * 54) * unit
                        p.move(to: CGPoint(x: 60 * unit, y: y))
                        var x = 60 * unit
                        var up = true
                        while x < w - 70 * unit {
                            x += 36 * unit
                            p.addQuadCurve(to: CGPoint(x: x, y: y),
                                           control: CGPoint(x: x - 18 * unit, y: y + (up ? -26 : 26) * unit))
                            up.toggle()
                        }
                    }
                }
                .stroke(Color(hex: 0x9C93B8), style: StrokeStyle(lineWidth: 12 * unit, lineCap: .round))
            } else {
                VStack(alignment: .leading, spacing: 30 * unit) {
                    Capsule().fill(.white.opacity(0.95)).frame(width: 300 * unit, height: 16 * unit)
                    Capsule().fill(.white.opacity(0.95)).frame(width: 250 * unit, height: 16 * unit)
                    Capsule().fill(.white.opacity(0.95)).frame(width: 170 * unit, height: 16 * unit)
                }
                .padding(.top, 56 * unit).padding(.leading, 60 * unit)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 84 * unit, weight: .bold))
                    .foregroundStyle(.white, Color(hex: 0x22C55E))
                    .offset(x: w - 70 * unit, y: -30 * unit)
            }
        }
        .frame(width: w, height: h, alignment: .topLeading)
        .compositingGroup()
        .shadow(color: .black.opacity(0.3), radius: 30 * unit, y: 16 * unit)
        .rotationEffect(.degrees(messy ? -4 : 4))
    }
}

// MARK: - Export

@MainActor
enum FeatureArtExport {
    /// Writes the header and Universal art, flat and as layers.
    static func run(folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let jobs: [(String, CGFloat, CGFloat, Bool)] = [
            ("product-page-header", 3840, 1646, true),
            ("universal", 5244, 2950, false),
        ]
        for (name, w, h, logo) in jobs {
            try write(FeatureArt(width: w, height: h, showsLogo: logo), w, h, opaque: true,
                      to: folder.appendingPathComponent("\(name)-\(Int(w))x\(Int(h)).png"))
            let layers: [(String, FeatureLayer)] = logo
                ? [("1-background", .background), ("2-art", .art), ("3-logo", .logo)]
                : [("1-background", .background), ("2-art", .art)]
            let layerFolder = folder.appendingPathComponent("\(name)-layers")
            try FileManager.default.createDirectory(at: layerFolder, withIntermediateDirectories: true)
            for (file, layer) in layers {
                try write(FeatureArt(width: w, height: h, showsLogo: logo, layer: layer), w, h,
                          opaque: layer == .background,
                          to: layerFolder.appendingPathComponent("\(file).png"))
            }
            print("Wrote \(name) (\(Int(w))×\(Int(h))) and its layers")
        }
    }

    private static func write<V: View>(_ view: V, _ w: CGFloat, _ h: CGFloat, opaque: Bool, to url: URL) throws {
        let renderer = ImageRenderer(content: view.environment(\.colorScheme, .dark))
        renderer.scale = 1
        renderer.isOpaque = opaque
        guard let image = renderer.cgImage else { throw NSError(domain: "feature", code: 1) }
        if opaque {
            try writeOpaque(image, width: Int(w), height: Int(h), to: url)
        } else {
            guard let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return }
            try data.write(to: url)
        }
    }
}
