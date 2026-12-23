//
//  BrandLogo.swift
//  KeyboardUI (shared)
//
//  The KIVO mark: one dark key lying on a dark purple floor. A typing
//  cursor and an arrow make its K, and its lower edge glows violet. Drawn in
//  vector SwiftUI so the in-app logo, splash and keyboard come from one source.
//  (The app icon PNGs use the same shapes, colors and measurements.)
//

import SwiftUI

// MARK: - Sparkle

/// Four-point AI sparkle with concave sides.
struct SparkleShape: Shape {
    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let rx = rect.width / 2, ry = rect.height / 2
        let pinch: CGFloat = 0.18
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - ry))
        p.addQuadCurve(to: CGPoint(x: c.x + rx, y: c.y), control: CGPoint(x: c.x + rx * pinch, y: c.y - ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + ry), control: CGPoint(x: c.x + rx * pinch, y: c.y + ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x - rx, y: c.y), control: CGPoint(x: c.x - rx * pinch, y: c.y + ry * pinch))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - ry), control: CGPoint(x: c.x - rx * pinch, y: c.y - ry * pinch))
        p.closeSubpath()
        return p
    }
}

// MARK: - Colors

struct KeyMarkPalette {
    var floor: Color
    var shadow: Color
    var cap: Color
    /// The glowing lower edge, lit and switched off.
    var edge: Color
    var edgeOff: Color
    var cursor: Color
    var arrow: Color

    static let standard = KeyMarkPalette(
        floor: Color(hex: 0x2E1A70), shadow: Color(hex: 0x1F1150), cap: Color(hex: 0x120A2B),
        edge: Color(hex: 0x7C5CFF), edgeOff: Color(hex: 0x46319C),
        cursor: .white, arrow: Color(hex: 0xA78FFF)
    )
    static let dark = KeyMarkPalette(
        floor: Color(hex: 0x130B2E), shadow: Color(hex: 0x0A0618), cap: Color(hex: 0x33207A),
        edge: Color(hex: 0x7C5CFF), edgeOff: Color(hex: 0x46319C),
        cursor: .white, arrow: Color(hex: 0xA78FFF)
    )
    /// The key on its own on a light screen (splash).
    static let onLight = KeyMarkPalette(
        floor: .clear, shadow: Color(hex: 0xD5CCF3), cap: Color(hex: 0x120A2B),
        edge: Color(hex: 0x7C5CFF), edgeOff: Color(hex: 0x4B3F7E),
        cursor: .white, arrow: Color(hex: 0xA78FFF)
    )
    /// Grayscale for the iOS tinted icon (the system applies the tint).
    static let tinted = KeyMarkPalette(
        floor: Color(hex: 0x161616), shadow: Color(hex: 0x0B0B0B), cap: Color(hex: 0x3A3A3A),
        edge: Color(hex: 0xA6A6A6), edgeOff: Color(hex: 0x5A5A5A),
        cursor: .white, arrow: Color(hex: 0xDADADA)
    )
}

// MARK: - Geometry

/// The key on a 1024-point square canvas, turned and seen from above.
/// Heights are measured straight up from the floor.
enum KeyMarkGeometry {
    static let canvas: CGFloat = 1024
    /// Top of the cap when the key is up, and when it's pressed.
    static let restingHeight: CGFloat = 83.88
    static let pressedHeight: CGFloat = 30
    static let shadowDrop: CGFloat = 46
    /// Where the key touches the floor.
    static let center = CGPoint(x: 512, y: 553.94)

    private static let half: CGFloat = 335
    private static let corner: CGFloat = 0.34 * half
    private static let turn = Angle.degrees(13).radians
    private static let foreshortening = CGFloat(sin(Angle.degrees(56).radians))

    /// Lays a flat drawing (centered on zero) onto the key at a height.
    private static func lay(at height: CGFloat) -> CGAffineTransform {
        let c = CGFloat(cos(turn)), s = CGFloat(sin(turn)), f = foreshortening
        return CGAffineTransform(a: c, b: s * f, c: -s, d: c * f, tx: center.x, ty: center.y - height)
    }

    /// The key's outline at a height.
    static func outline(at height: CGFloat) -> Path {
        Path(roundedRect: CGRect(x: -half, y: -half, width: half * 2, height: half * 2),
             cornerRadius: corner, style: .circular)
            .applying(lay(at: height))
    }

    /// Everything the outline covers while moving between two heights: the
    /// key's side, or its shadow.
    static func side(from low: CGFloat, to high: CGFloat) -> Path {
        let c = CGFloat(cos(turn)), s = CGFloat(sin(turn))
        let reach = (half - corner) * (c + s) + corner
        let tilt = (half - corner) * (s - c) * foreshortening
        var path = outline(at: low)
        path.addPath(outline(at: high))
        path.addLines([
            CGPoint(x: center.x - reach, y: center.y - tilt - low),
            CGPoint(x: center.x - reach, y: center.y - tilt - high),
            CGPoint(x: center.x + reach, y: center.y + tilt - high),
            CGPoint(x: center.x + reach, y: center.y + tilt - low)
        ])
        path.closeSubpath()
        return path
    }

    static func cursor(at height: CGFloat) -> Path { letter(height: 1.32 * half).cursor.applying(lay(at: height)) }
    static func arrow(at height: CGFloat) -> Path { letter(height: 1.32 * half).arrow.applying(lay(at: height)) }

    /// The K, centered on zero: a typing cursor and an arrow.
    static func letter(height: CGFloat) -> (cursor: Path, arrow: Path) {
        let weight = height * 0.225, reach = height * 0.47
        let left = -(weight * 2.17 + reach) / 2
        let tip = left + weight * 1.67
        let rise = (height - weight) / 2

        let cursor = Path(roundedRect: CGRect(x: left, y: -height / 2, width: weight, height: height),
                          cornerRadius: weight / 2, style: .circular)
        var line = Path()
        line.move(to: CGPoint(x: tip + reach, y: -rise))
        line.addLine(to: CGPoint(x: tip, y: 0))
        line.addLine(to: CGPoint(x: tip + reach, y: rise))
        let arrow = line.strokedPath(StrokeStyle(lineWidth: weight, lineCap: .round, lineJoin: .round))
        return (cursor, arrow)
    }
}

/// A path drawn on the 1024-point canvas, scaled to fit.
private struct CanvasPath: Shape {
    let source: Path

    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / KeyMarkGeometry.canvas
        return source.applying(CGAffineTransform(translationX: rect.minX, y: rect.minY).scaledBy(x: scale, y: scale))
    }
}

// MARK: - The key

/// The key without its floor. `press` moves the cap down (0 up, 1 pressed) and
/// `light` switches the violet edge and the K on (0 off, 1 lit); both animate.
struct KeyMark: View, Animatable {
    var size: CGFloat
    var palette: KeyMarkPalette = .standard
    var press: CGFloat = 0
    var light: CGFloat = 1

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(press, light) }
        set { (press, light) = (newValue.first, newValue.second) }
    }

    var body: some View {
        let up = KeyMarkGeometry.restingHeight, down = KeyMarkGeometry.pressedHeight
        let height = max(8, up + (down - up) * press)
        let side = CanvasPath(source: KeyMarkGeometry.side(from: 0, to: height))

        ZStack {
            CanvasPath(source: KeyMarkGeometry.side(from: -KeyMarkGeometry.shadowDrop, to: 0)).fill(palette.shadow)
            side.fill(palette.edgeOff)
            side.fill(palette.edge).opacity(light)
            CanvasPath(source: KeyMarkGeometry.outline(at: height)).fill(palette.cap)
            CanvasPath(source: KeyMarkGeometry.cursor(at: height)).fill(palette.cursor).opacity(0.45 + 0.55 * light)
            CanvasPath(source: KeyMarkGeometry.arrow(at: height)).fill(palette.arrow).opacity(0.35 + 0.65 * light)
        }
        .frame(width: size, height: size)
        // The K must never be mirrored in right-to-left languages.
        .environment(\.layoutDirection, .leftToRight)
    }
}

// MARK: - App icon artwork

/// The full icon: the key on its dark purple floor. `rounded` is off for the
/// exported icon (iOS applies its own mask) and on for in-app tiles.
struct AppIconArtwork: View {
    enum Style { case standard, dark, tinted }

    var size: CGFloat
    var style: Style = .standard
    var rounded: Bool = true

    private var palette: KeyMarkPalette {
        switch style {
        case .standard: .standard
        case .dark: .dark
        case .tinted: .tinted
        }
    }

    var body: some View {
        KeyMark(size: size, palette: palette)
            .background(palette.floor)
            .clipShape(RoundedRectangle(cornerRadius: rounded ? size * 0.2237 : 0, style: .continuous))
    }
}

// MARK: - In-app marks

/// Small brand mark for top bars and heroes: the app icon as a tile. At very
/// small sizes the whole key gets too fine, so only its K is drawn.
struct BrandMark: View {
    var size: CGFloat = 36

    var body: some View {
        Group {
            if size < 32 {
                LetterTile(size: size)
            } else {
                AppIconArtwork(size: size)
            }
        }
        .shadow(color: Theme.ink.opacity(0.18), radius: size * 0.12, x: 0, y: size * 0.06)
        .accessibilityHidden(true)
    }
}

private struct LetterTile: View {
    let size: CGFloat
    private let palette = KeyMarkPalette.standard

    var body: some View {
        let letter = KeyMarkGeometry.letter(height: size * 0.62)
        let middle = CGAffineTransform(translationX: size / 2, y: size / 2)
        ZStack {
            letter.cursor.applying(middle).fill(palette.cursor)
            letter.arrow.applying(middle).fill(palette.arrow)
        }
        .frame(width: size, height: size)
        .background(palette.floor)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.2237, style: .continuous))
        // The K must never be mirrored in right-to-left languages.
        .environment(\.layoutDirection, .leftToRight)
    }
}

/// The K alone, in one line of color: its cursor and its arrow.
struct KeyLetter: View {
    let height: CGFloat
    var cursor: Color = .white
    var arrow: Color = Color(hex: 0xD3C8FF)

    var body: some View {
        let letter = KeyMarkGeometry.letter(height: height)
        let width = height * (0.225 * 2.17 + 0.47)
        let middle = CGAffineTransform(translationX: width / 2, y: height / 2)
        ZStack {
            letter.cursor.applying(middle).fill(cursor)
            letter.arrow.applying(middle).fill(arrow)
        }
        .frame(width: width, height: height)
        // The K must never be mirrored in right-to-left languages.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

/// The K with a spark on its arrow: the button that opens the AI tools.
struct KeySparkIcon: View {
    /// Height of the K; the spark stands out above it.
    var height: CGFloat = 17
    var color: Color = .white

    var body: some View {
        let spark = height * 0.65
        KeyLetter(height: height, cursor: color)
            .padding(.trailing, spark * 0.9)
            .overlay(alignment: .topTrailing) {
                SparkleShape().fill(color)
                    .frame(width: spark, height: spark)
                    .offset(x: spark * 0.24, y: -spark * 0.48)
            }
            // Centered by eye: the spark is lighter than the K.
            .offset(x: -spark * 0.06, y: spark * 0.18)
            .environment(\.layoutDirection, .leftToRight)
            .accessibilityHidden(true)
    }
}

/// Mark + "KIVO" wordmark, for headers.
struct BrandLockup: View {
    var size: CGFloat = 30
    var color: Color = Theme.textPrimary

    var body: some View {
        HStack(spacing: 10) {
            BrandMark(size: size)
            // Brand name: never translated.
            Text(verbatim: "KIVO")
                .font(BrandFont.wordmark(size: size * 0.66))
                .tracking(BrandFont.tracking(size: size * 0.66))
                .foregroundStyle(color)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "KIVO"))
    }
}

// MARK: - Logo keycap (lettered key, used in the Singlish → English illustration)

struct LogoKeycap: View {
    enum Tone { case ink, violet }

    let label: String
    var tone: Tone = .ink
    var width: CGFloat
    var height: CGFloat
    var fontSize: CGFloat

    var body: some View {
        let radius = height * 0.11
        let lip = max(2, height * 0.05)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        Text(label)
            .font(.system(size: fontSize, weight: .heavy))
            .fontWidth(.expanded)
            .foregroundStyle(.white)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .padding(.horizontal, height * 0.08)
            .frame(width: width, height: height)
            .background(shape.fill(tone == .violet ? Theme.accent : Theme.ink))
            .background(shape.fill(tone == .violet ? Theme.keyLipViolet : Theme.keyLipInk).offset(y: lip))
            .shadow(color: (tone == .violet ? Theme.accent : Theme.ink).opacity(0.22),
                    radius: height * 0.08, x: 0, y: height * 0.06)
    }
}

#Preview {
    VStack(spacing: 32) {
        HStack(spacing: 16) {
            AppIconArtwork(size: 110)
            AppIconArtwork(size: 110, style: .dark)
            AppIconArtwork(size: 110, style: .tinted)
        }
        HStack(spacing: 24) {
            KeyMark(size: 150, press: 1, light: 0)
            KeyMark(size: 150)
        }
        .background(KeyMarkPalette.standard.floor)
        BrandLockup()
    }
    .padding()
}
