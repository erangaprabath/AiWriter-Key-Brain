//
//  ToolIcon.swift
//  KeyboardUI (shared)
//
//  KIVO's own icons for every AI tool and tone, used in the keyboard and
//  the app instead of SF Symbols and emoji. One style for all of them: drawn
//  on a 24 × 24 grid, a soft fill (the color at low opacity) behind rounded
//  1.8 pt outlines, so they read as one family in light, dark and on the
//  violet "To English" tile.
//
//  The icons are ordinary SwiftUI shapes, not a Canvas: a Canvas is drawn
//  into its own bitmap, which in the keyboard extension sometimes stayed
//  empty (after the keyboard reappeared or switched light/dark), so icons
//  went missing. Shapes redraw with the rest of the keyboard.
//

import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// Two-tone line icons (Phosphor Icons, duotone, MIT licence: see
/// ToolIcons-LICENSE.txt) in ToolIcons.xcassets, as vector template images
/// colored with each tool's own color. Where an icon isn't there (the macOS
/// screenshot renderer) the drawn icons below are used instead.
enum IconImages {
    private static var known: [String: Bool] = [:]

    static func has(_ name: String) -> Bool {
        if let cached = known[name] { return cached }
        #if canImport(UIKit)
        let found = UIImage(named: name) != nil
        #else
        let found = macImage(name) != nil
        #endif
        known[name] = found
        return found
    }

    /// The picture's pixels, to cut frames out of.
    static func pixels(_ name: String) -> CGImage? {
        #if canImport(UIKit)
        return UIImage(named: name)?.cgImage
        #else
        return macImage(name)?.cgImage(forProposedRect: nil, context: nil, hints: nil)
        #endif
    }

    /// The icon as a SwiftUI image: from the asset catalog in the app, or
    /// straight from the catalog's files in the macOS screenshot renderer
    /// (run from the project folder).
    static func image(_ name: String) -> Image {
        #if canImport(UIKit)
        return Image(name)
        #else
        if let ns = macImage(name) { return Image(nsImage: ns) }
        return Image(systemName: "questionmark")
        #endif
    }

    #if !canImport(UIKit) && canImport(AppKit)
    private static var macCache: [String: NSImage] = [:]
    private static func macImage(_ name: String) -> NSImage? {
        if let cached = macCache[name] { return cached }
        // KIVO for Mac ships the catalog; the screenshot renderer reads the files.
        if let bundled = NSImage(named: name) {
            macCache[name] = bundled
            return bundled
        }
        let path = "KeyboardUI/ToolIcons.xcassets/\(name).imageset/\(name).svg"
        guard let image = NSImage(contentsOfFile: path) else { return nil }
        image.isTemplate = true
        macCache[name] = image
        return image
    }
    #endif
}

/// A vector icon in one color: the tool's own color, or the color the
/// caller passes (white on a filled button or the violet To English tile).
private struct IconImage: View {
    let name: String
    let size: CGFloat
    let color: Color

    var body: some View {
        IconImages.image(name).renderingMode(.template).resizable().interpolation(.high)
            .aspectRatio(contentMode: .fit)
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

struct ToolIcon: View {
    @Environment(\.keyboardPalette) private var palette
    let mode: RefineMode
    var size: CGFloat = 20
    /// Outline color (the soft fill is the same, faded). nil uses the tool's
    /// own color, lighter on dark keyboards.
    var color: Color? = nil

    var body: some View {
        if IconImages.has("tool.\(mode.rawValue)") {
            IconImage(name: "tool.\(mode.rawValue)", size: size,
                      color: color ?? mode.iconTint(dark: palette.isDark))
        } else {
            IconArtwork(layers: ToolIconArt.layers(for: mode), size: size,
                        tint: color ?? mode.iconTint(dark: palette.isDark))
        }
    }
}

/// A quick-strip button's icon: a tool's icon, or the Reply icon.
struct QuickToolIcon: View {
    @Environment(\.keyboardPalette) private var palette
    let tool: QuickTool
    var size: CGFloat = 20
    var color: Color? = nil

    var body: some View {
        switch tool {
        case .mode(let mode):
            ToolIcon(mode: mode, size: size, color: color)
        case .reply:
            if IconImages.has("quick.reply") {
                IconImage(name: "quick.reply", size: size,
                          color: color ?? tool.iconTint(dark: palette.isDark))
            } else {
                IconArtwork(layers: ToolIconArt.replyLayers, size: size,
                            tint: color ?? tool.iconTint(dark: palette.isDark))
            }
        case .simplifyMessage:
            ToolIcon(mode: .simplify, size: size, color: color)
        case .translateMessage:
            ToolIcon(mode: .translate, size: size, color: color)
        case .write(let situation):
            SituationIcon(situation: situation, size: size, color: color)
        }
    }
}

/// The tool's icon, or a lock while AI tools are locked.
struct ToolIconOrLock: View {
    @Environment(\.keyboardPalette) private var palette
    let tool: QuickTool
    let isLocked: Bool
    var size: CGFloat = 18
    var color: Color? = nil

    var body: some View {
        if isLocked {
            Image(systemName: "lock.fill")
                .font(.system(size: size * 0.7, weight: .semibold))
                .foregroundStyle(color ?? palette.accentIcon)
                .frame(width: size, height: size)
        } else {
            QuickToolIcon(tool: tool, size: size, color: color)
        }
    }
}

/// A situation's icon on the Write tab (same style as the tools).
struct SituationIcon: View {
    @Environment(\.keyboardPalette) private var palette
    let situation: WritingSituation
    var size: CGFloat = 20
    var color: Color? = nil

    var body: some View {
        if IconImages.has("situation.\(situation.rawValue)") {
            IconImage(name: "situation.\(situation.rawValue)", size: size,
                      color: color ?? situation.iconTint(dark: palette.isDark))
        } else {
            IconArtwork(layers: SituationIconArt.layers(for: situation), size: size,
                        tint: color ?? situation.iconTint(dark: palette.isDark))
        }
    }
}

// MARK: - Colors

extension WritingSituation {
    func iconTint(dark: Bool) -> Color {
        let (light, darkHex): (UInt, UInt) = {
            switch self {
            case .leaveRequest:    return (0x2563EB, 0x60A5FA)   // blue
            case .runningLate:     return (0xEA580C, 0xFB923C)   // orange
            case .apology:         return (0xE11D48, 0xFB7185)   // rose
            case .thankYou:        return (0xDB2777, 0xF472B6)   // pink
            case .askToMeet:       return (0x0D9488, 0x2DD4BF)   // teal
            case .followUp:        return (0x4F46E5, 0x818CF8)   // indigo
            case .sayNo:           return (0x64748B, 0xA5B4C8)   // slate
            case .complaint:       return (0xDC2626, 0xF87171)   // red
            case .refund:          return (0x16A34A, 0x4ADE80)   // green
            case .congratulations: return (0xD97706, 0xFBBF24)   // amber
            case .introduce:       return (0x0284C7, 0x38BDF8)   // sky
            case .birthday:        return (0xC026D3, 0xE879F9)   // fuchsia
            case .socialPost:      return (0x7C3AED, 0xA78BFA)   // violet
            }
        }()
        return Color(hex: dark ? darkHex : light)
    }
}

extension QuickTool {
    func iconTint(dark: Bool) -> Color {
        switch self {
        case .mode(let mode): return mode.iconTint(dark: dark)
        case .reply: return Color(hex: dark ? 0x22D3EE : 0x0891B2)   // cyan
        case .simplifyMessage: return RefineMode.simplify.iconTint(dark: dark)
        case .translateMessage: return RefineMode.translate.iconTint(dark: dark)
        case .write(let situation): return situation.iconTint(dark: dark)
        }
    }
}

extension RefineMode {
    /// Each tool and tone has its own color, so they're easy to tell apart.
    /// The light shades keep at least 3:1 contrast on white; the dark ones
    /// are brighter for dark keyboards.
    func iconTint(dark: Bool) -> Color {
        let (light, darkHex): (UInt, UInt) = {
            switch self {
            case .transliterate: return (0x6D4AFF, 0xA58BFF)   // violet: the main tool
            case .improve:       return (0xD97706, 0xFBBF24)   // amber
            case .grammar:       return (0x16A34A, 0x4ADE80)   // green
            case .rephrase:      return (0x2563EB, 0x60A5FA)   // blue
            case .summarize:     return (0x0D9488, 0x2DD4BF)   // teal
            case .makeLonger:    return (0xEA580C, 0xFB923C)   // orange
            case .humanize:      return (0xDB2777, 0xF472B6)   // pink
            case .simplify:      return (0x65A30D, 0xA3E635)   // lime (cyan is Reply's)
            case .translate:     return (0x4F46E5, 0x818CF8)   // indigo
            case .explain:       return (0xB45309, 0xFACC15)   // gold
            case .formal:        return (0x1E40AF, 0x93C5FD)   // navy
            case .casual:        return (0x0284C7, 0x38BDF8)   // sky
            case .positive:      return (0xCA8A04, 0xFCD34D)   // sunny gold
            case .worried:       return (0x64748B, 0xA5B4C8)   // slate
            case .friendly:      return (0xE11D48, 0xFB7185)   // rose
            case .relaxed:       return (0x059669, 0x34D399)   // mint
            case .direct:        return (0xDC2626, 0xF87171)   // red
            case .confident:     return (0x9333EA, 0xC084FC)   // purple
            case .compose:       return (0x4F46E5, 0x818CF8)   // indigo
            case .flirty:        return (0xC026D3, 0xE879F9)   // fuchsia
            case .romantic:      return (0x9F1239, 0xFDA4AF)   // deep rose
            case .pickupLine:    return (0xC2410C, 0xFB923C)   // coral
            }
        }()
        return Color(hex: dark ? darkHex : light)
    }
}

// MARK: - Rendering

/// One layer of an icon, in 24 × 24 grid units.
enum IconLayer {
    case stroke(Path, width: CGFloat, opacity: Double)
    case fill(Path, opacity: Double)
    case text(String, at: CGPoint, size: CGFloat)
}

/// Draws an icon's layers as shapes in the tint color, scaled to `size`.
struct IconArtwork: View {
    let layers: [IconLayer]
    let size: CGFloat
    let tint: Color

    var body: some View {
        let scale = size / 24
        let transform = CGAffineTransform(scaleX: scale, y: scale)
        ZStack(alignment: .topLeading) {
            ForEach(layers.indices, id: \.self) { index in
                switch layers[index] {
                case .stroke(let path, let width, let opacity):
                    path.applying(transform)
                        .stroke(tint.opacity(opacity),
                                style: StrokeStyle(lineWidth: width * scale, lineCap: .round, lineJoin: .round))
                case .fill(let path, let opacity):
                    path.applying(transform).fill(tint.opacity(opacity))
                case .text(let string, let point, let fontSize):
                    Text(verbatim: string)
                        .font(.system(size: fontSize * scale, weight: .heavy, design: .rounded))
                        .foregroundStyle(tint)
                        .fixedSize()
                        .position(x: point.x * scale, y: point.y * scale)
                }
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

// MARK: - Drawing

/// Collects an icon's layers, in 24 × 24 grid units. Back-to-back layers in
/// the same style are merged into one path, so each icon is only a few shapes.
struct IconPen {
    var lineWidth: CGFloat = 1.8
    private(set) var layers: [IconLayer] = []

    mutating func stroke(_ path: Path, width: CGFloat? = nil, opacity: Double = 1) {
        let width = width ?? lineWidth
        if case .stroke(var last, let lastWidth, let lastOpacity) = layers.last,
           lastWidth == width, lastOpacity == opacity {
            last.addPath(path)
            layers[layers.count - 1] = .stroke(last, width: width, opacity: opacity)
        } else {
            layers.append(.stroke(path, width: width, opacity: opacity))
        }
    }

    /// The soft duotone fill.
    mutating func soft(_ path: Path, opacity: Double = 0.22) {
        fill(path, opacity: opacity)
    }

    mutating func solid(_ path: Path) {
        fill(path, opacity: 1)
    }

    mutating func text(_ string: String, at point: CGPoint, size: CGFloat) {
        layers.append(.text(string, at: point, size: size))
    }

    private mutating func fill(_ path: Path, opacity: Double) {
        if case .fill(var last, let lastOpacity) = layers.last, lastOpacity == opacity {
            last.addPath(path)
            layers[layers.count - 1] = .fill(last, opacity: opacity)
        } else {
            layers.append(.fill(path, opacity: opacity))
        }
    }
}

// Path helpers, in grid units.
private func line(_ points: CGPoint...) -> Path {
    var path = Path()
    guard let first = points.first else { return path }
    path.move(to: first)
    for point in points.dropFirst() { path.addLine(to: point) }
    return path
}

private func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

private func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
}

private func rounded(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat) -> Path {
    Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r, style: .continuous)
}

private func curve(_ from: CGPoint, _ to: CGPoint, control: CGPoint) -> Path {
    var path = Path()
    path.move(to: from)
    path.addQuadCurve(to: to, control: control)
    return path
}

private func arc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, from: Double, to: Double) -> Path {
    var path = Path()
    path.addArc(center: pt(x, y), radius: r, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false)
    return path
}

/// A four-point sparkle, like the one in the logo.
private func sparkle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
    let pinch: CGFloat = 0.22
    var path = Path()
    path.move(to: pt(x, y - r))
    path.addQuadCurve(to: pt(x + r, y), control: pt(x + r * pinch, y - r * pinch))
    path.addQuadCurve(to: pt(x, y + r), control: pt(x + r * pinch, y + r * pinch))
    path.addQuadCurve(to: pt(x - r, y), control: pt(x - r * pinch, y + r * pinch))
    path.addQuadCurve(to: pt(x, y - r), control: pt(x - r * pinch, y - r * pinch))
    path.closeSubpath()
    return path
}

/// A speech bubble with a small tail at the bottom-left or bottom-right.
private func bubble(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, tailRight: Bool) -> Path {
    var path = rounded(x, y, w, h, 3.2)
    let tx = tailRight ? x + w - 4.2 : x + 4.2
    let dir: CGFloat = tailRight ? 1 : -1
    path.move(to: pt(tx - 1.6 * dir, y + h - 0.2))
    path.addLine(to: pt(tx + 1.4 * dir, y + h + 2.8))
    path.addLine(to: pt(tx + 1.2 * dir, y + h - 0.2))
    return path
}

/// A round face outline with its soft fill.
private func face(_ pen: inout IconPen) {
    pen.soft(circle(12, 12, 9))
    pen.stroke(circle(12, 12, 9))
}

/// A heart centred at (x, y), `w` wide.
private func heart(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) -> Path {
    let s = w / 18
    func p(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { pt(x + dx * s, y + dy * s) }
    var path = Path()
    path.move(to: p(0, 8))
    path.addCurve(to: p(-9, -2.5), control1: p(-5.5, 4.5), control2: p(-9, 1.5))
    path.addCurve(to: p(0, -4.5), control1: p(-9, -8), control2: p(-2, -9))
    path.addCurve(to: p(9, -2.5), control1: p(2, -9), control2: p(9, -8))
    path.addCurve(to: p(0, 8), control1: p(9, 1.5), control2: p(5.5, 4.5))
    path.closeSubpath()
    return path
}

private func arrowHead(at tip: CGPoint, angle: Double, size: CGFloat = 2.6) -> Path {
    let a = angle * .pi / 180
    let left = CGPoint(x: tip.x - size * cos(a - .pi / 5), y: tip.y - size * sin(a - .pi / 5))
    let right = CGPoint(x: tip.x - size * cos(a + .pi / 5), y: tip.y - size * sin(a + .pi / 5))
    return line(left, tip, right)
}

enum SituationIconArt {

    private static let cache: [WritingSituation: [IconLayer]] = Dictionary(
        uniqueKeysWithValues: WritingSituation.allCases.map { situation in
            var pen = IconPen()
            draw(situation, with: &pen)
            return (situation, pen.layers)
        })

    static func layers(for situation: WritingSituation) -> [IconLayer] { cache[situation] ?? [] }

    private static func draw(_ situation: WritingSituation, with pen: inout IconPen) {
        switch situation {
        case .leaveRequest:
            // A calendar with a tick.
            let page = rounded(3, 4.5, 18, 16.5, 3.5)
            pen.soft(page)
            pen.stroke(page)
            pen.stroke(line(pt(3.5, 9.5), pt(20.5, 9.5)))
            pen.stroke(line(pt(8, 2.8), pt(8, 6.2)))
            pen.stroke(line(pt(16, 2.8), pt(16, 6.2)))
            pen.stroke(line(pt(8.6, 14.8), pt(11, 17.2), pt(15.6, 12.6)), width: 2)

        case .runningLate:
            // A clock.
            pen.soft(circle(12, 13, 8.2))
            pen.stroke(circle(12, 13, 8.2))
            pen.stroke(line(pt(12, 8.6), pt(12, 13), pt(15.2, 15)), width: 2)
            pen.stroke(line(pt(10, 2.8), pt(14, 2.8)))

        case .apology:
            // A plaster: making up.
            let band = Path(roundedRect: CGRect(x: 2.5, y: 8, width: 19, height: 8), cornerRadius: 4, style: .continuous)
                .applying(CGAffineTransform(translationX: -12, y: -12).concatenating(CGAffineTransform(rotationAngle: -.pi / 4))
                    .concatenating(CGAffineTransform(translationX: 12, y: 12)))
            pen.soft(band)
            pen.stroke(band)
            pen.solid(circle(10.6, 12, 0.9))
            pen.solid(circle(13.4, 12, 0.9))
            pen.solid(circle(12, 10.6, 0.9))
            pen.solid(circle(12, 13.4, 0.9))

        case .thankYou:
            // A heart and a sparkle.
            let shape = heart(11.5, 13.4, 17)
            pen.soft(shape, opacity: 0.28)
            pen.stroke(shape)
            pen.solid(sparkle(19.6, 5, 2.6))

        case .askToMeet:
            // Two people.
            pen.soft(circle(8.4, 8.2, 3))
            pen.stroke(circle(8.4, 8.2, 3))
            pen.stroke(curve(pt(2.8, 19.5), pt(14, 19.5), control: pt(8.4, 11.5)))
            pen.soft(circle(16.2, 9.2, 2.6))
            pen.stroke(circle(16.2, 9.2, 2.6), opacity: 0.7)
            pen.stroke(curve(pt(15.6, 15.2), pt(21.4, 19.5), control: pt(20.6, 13.6)), opacity: 0.7)

        case .followUp:
            // A paper plane.
            var plane = Path()
            plane.move(to: pt(2.8, 11.2))
            plane.addLine(to: pt(21.2, 3.6))
            plane.addLine(to: pt(14.6, 20.4))
            plane.addLine(to: pt(11.4, 13.6))
            plane.closeSubpath()
            pen.soft(plane)
            pen.stroke(plane)
            pen.stroke(line(pt(11.4, 13.6), pt(21.2, 3.6)))

        case .sayNo:
            // A "no" sign.
            pen.soft(circle(12, 12, 8.6))
            pen.stroke(circle(12, 12, 8.6))
            pen.stroke(line(pt(6, 6), pt(18, 18)), width: 2)

        case .complaint:
            // A bubble with "!".
            let chat = bubble(2.5, 3, 19, 13.5, tailRight: false)
            pen.soft(chat)
            pen.stroke(chat)
            pen.stroke(line(pt(12, 6), pt(12, 10.4)), width: 2.2)
            pen.solid(circle(12, 13.1, 1.15))

        case .refund:
            // A coin with an arrow back.
            pen.soft(circle(11, 13.4, 7.6))
            pen.stroke(circle(11, 13.4, 7.6))
            pen.text("$", at: pt(11, 13.6), size: 9)
            pen.stroke(curve(pt(14.6, 4.2), pt(21.2, 9.6), control: pt(20.6, 3.8)))
            pen.stroke(arrowHead(at: pt(21.2, 9.6), angle: 80))

        case .congratulations:
            // A party popper.
            var cone = Path()
            cone.move(to: pt(3.4, 20.6))
            cone.addLine(to: pt(8.2, 8.6))
            cone.addLine(to: pt(15.4, 15.8))
            cone.closeSubpath()
            pen.soft(cone, opacity: 0.3)
            pen.stroke(cone)
            pen.solid(sparkle(17.6, 5.6, 2.6))
            pen.solid(circle(20.4, 12.2, 1.1))
            pen.solid(circle(11.8, 4, 1))
            pen.stroke(curve(pt(13.4, 10.4), pt(19.6, 15.6), control: pt(18.8, 9.4)), width: 1.5)

        case .introduce:
            // An ID card.
            let card = rounded(2.5, 5, 19, 14, 3)
            pen.soft(card)
            pen.stroke(card)
            pen.stroke(circle(8.2, 10.6, 2.2))
            pen.stroke(curve(pt(4.8, 16.2), pt(11.6, 16.2), control: pt(8.2, 12.6)))
            pen.stroke(line(pt(14, 10.2), pt(18.6, 10.2)), width: 1.5, opacity: 0.55)
            pen.stroke(line(pt(14, 13.6), pt(17.4, 13.6)), width: 1.5, opacity: 0.55)

        case .birthday:
            // A cake with a candle.
            let cake = rounded(4, 11.2, 16, 9.4, 2.6)
            pen.soft(cake)
            pen.stroke(cake)
            pen.stroke(curve(pt(4.4, 15), pt(19.6, 15), control: pt(12, 17.6)), width: 1.5, opacity: 0.6)
            pen.stroke(line(pt(12, 6.8), pt(12, 11.2)), width: 2)
            pen.solid(sparkle(12, 4, 2))

        case .socialPost:
            // A megaphone: sharing with everyone.
            let horn = line(pt(4, 10), pt(8, 10), pt(17, 5.5), pt(17, 18.5), pt(8, 14), pt(4, 14), pt(4, 10))
            pen.soft(horn)
            pen.stroke(horn)
            pen.stroke(line(pt(8, 14), pt(9.5, 19), pt(12, 19), pt(11, 15.4)))
            pen.stroke(line(pt(20, 10), pt(20, 14)), width: 2)
        }
    }
}

enum ToolIconArt {

    /// Every tool's layers, worked out once.
    private static let cache: [RefineMode: [IconLayer]] = Dictionary(
        uniqueKeysWithValues: RefineMode.allCases.map { mode in
            var pen = IconPen()
            draw(mode, with: &pen)
            return (mode, pen.layers)
        })

    static func layers(for mode: RefineMode) -> [IconLayer] { cache[mode] ?? [] }

    static let replyLayers: [IconLayer] = {
        var pen = IconPen()
        drawReply(with: &pen)
        return pen.layers
    }()

    /// Reply: a chat bubble with a curved arrow back.
    static func drawReply(with pen: inout IconPen) {
        let chat = bubble(2.5, 3, 19, 13.5, tailRight: false)
        pen.soft(chat)
        pen.stroke(chat)
        var arrow = Path()
        arrow.move(to: pt(16.5, 12.5))
        arrow.addQuadCurve(to: pt(8.2, 8.4), control: pt(16.5, 8.4))
        pen.stroke(arrow, width: 2)
        pen.stroke(line(pt(10.8, 5.6), pt(7.9, 8.4), pt(10.8, 11.2)), width: 2)
    }

    static func draw(_ mode: RefineMode, with pen: inout IconPen) {
        switch mode {

        // MARK: Tools

        case .transliterate:
            // Any language (dots) → English ("A").
            let back = bubble(2, 2.5, 11, 8, tailRight: false)
            pen.soft(back)
            pen.stroke(back)
            for x in [5.0, 7.5, 10.0] { pen.solid(circle(x, 6.5, 0.95)) }
            let front = bubble(10, 11, 12, 9, tailRight: true)
            pen.soft(front, opacity: 0.32)
            pen.stroke(front)
            pen.text("A", at: pt(16, 15.6), size: 7.6)

        case .improve:
            // Magic wand with sparkles.
            pen.stroke(line(pt(4.2, 19.8), pt(14.2, 9.8)), width: 2.4)
            pen.soft(circle(16.6, 7.4, 4.6), opacity: 0.2)
            pen.solid(sparkle(16.6, 7.4, 3.6))
            pen.solid(sparkle(20.4, 13.4, 1.9))
            pen.solid(sparkle(10.6, 4.2, 1.5))

        case .grammar:
            // "A" with a check.
            pen.stroke(line(pt(3.6, 18.5), pt(8.3, 5.5), pt(13, 18.5)))
            pen.stroke(line(pt(5.4, 14), pt(11.2, 14)))
            pen.soft(circle(17.4, 13.6, 5.2))
            pen.stroke(line(pt(14.7, 13.7), pt(16.7, 15.8), pt(20.4, 11.3)), width: 2)

        case .rephrase:
            // Two arrows turning the words around.
            pen.soft(circle(12, 12, 8.4), opacity: 0.16)
            pen.stroke(arc(12, 12, 7, from: 200, to: 330))
            pen.stroke(arrowHead(at: pt(12 + 7 * cos(330 * .pi / 180), 12 + 7 * sin(330 * .pi / 180)), angle: 60))
            pen.stroke(arc(12, 12, 7, from: 20, to: 150))
            pen.stroke(arrowHead(at: pt(12 + 7 * cos(150 * .pi / 180), 12 + 7 * sin(150 * .pi / 180)), angle: 240))
            pen.stroke(line(pt(9.5, 12), pt(14.5, 12)), width: 2)

        case .summarize:
            // A page of lines, ending in one bold line.
            let page = rounded(3.5, 3, 17, 18, 4.5)
            pen.soft(page)
            pen.stroke(page)
            pen.stroke(line(pt(7.5, 8.5), pt(16.5, 8.5)), width: 1.5, opacity: 0.55)
            pen.stroke(line(pt(7.5, 12), pt(16.5, 12)), width: 1.5, opacity: 0.55)
            pen.stroke(line(pt(7.5, 16), pt(12.5, 16)), width: 2.6)

        case .makeLonger:
            // Lines, plus more.
            pen.stroke(line(pt(3.5, 7), pt(13, 7)))
            pen.stroke(line(pt(3.5, 11.5), pt(11, 11.5)))
            pen.stroke(line(pt(3.5, 16), pt(9, 16)))
            pen.soft(circle(17.3, 14.7, 4.8))
            pen.stroke(circle(17.3, 14.7, 4.8))
            pen.stroke(line(pt(17.3, 12.3), pt(17.3, 17.1)), width: 1.7)
            pen.stroke(line(pt(14.9, 14.7), pt(19.7, 14.7)), width: 1.7)

        case .humanize:
            // A person, speaking.
            pen.soft(circle(9.5, 8, 3.8))
            pen.stroke(circle(9.5, 8, 3.8))
            var body = Path()
            body.move(to: pt(2.8, 20.5))
            body.addQuadCurve(to: pt(16.2, 20.5), control: pt(9.5, 11.5))
            pen.soft(body)
            pen.stroke(body)
            pen.stroke(arc(15.5, 8, 2.6, from: -40, to: 40))
            pen.stroke(arc(15.5, 8, 5.4, from: -42, to: 42), opacity: 0.6)

        case .simplify:
            // A tangled line made straight.
            var squiggle = Path()
            squiggle.move(to: pt(3.5, 8))
            squiggle.addCurve(to: pt(12, 8), control1: pt(6, 3), control2: pt(9, 13))
            squiggle.addCurve(to: pt(20.5, 8), control1: pt(15, 3), control2: pt(18, 13))
            pen.stroke(squiggle, opacity: 0.55)
            pen.soft(rounded(3, 14, 18, 6, 3))
            pen.stroke(line(pt(5.5, 17), pt(18.5, 17)), width: 2.2)

        case .translate:
            // A globe.
            pen.soft(circle(12, 12, 8.6))
            pen.stroke(circle(12, 12, 8.6))
            pen.stroke(Path(ellipseIn: CGRect(x: 8.2, y: 3.4, width: 7.6, height: 17.2)))
            pen.stroke(line(pt(3.6, 12), pt(20.4, 12)))
            pen.stroke(curve(pt(5, 7.4), pt(19, 7.4), control: pt(12, 9.4)), width: 1.4, opacity: 0.6)
            pen.stroke(curve(pt(5, 16.6), pt(19, 16.6), control: pt(12, 14.6)), width: 1.4, opacity: 0.6)

        case .explain:
            // A light bulb.
            var bulb = Path()
            bulb.move(to: pt(9.4, 16))
            bulb.addCurve(to: pt(12, 3.5), control1: pt(4.5, 12.5), control2: pt(6, 3.5))
            bulb.addCurve(to: pt(14.6, 16), control1: pt(18, 3.5), control2: pt(19.5, 12.5))
            bulb.closeSubpath()
            pen.soft(bulb)
            pen.stroke(bulb)
            pen.stroke(line(pt(9.6, 18.6), pt(14.4, 18.6)))
            pen.stroke(line(pt(10.6, 21), pt(13.4, 21)))
            pen.stroke(line(pt(12, 16), pt(12, 12.5)), width: 1.5, opacity: 0.6)

        // MARK: Tones

        case .formal:
            // A tie and collar.
            pen.stroke(line(pt(6, 3.2), pt(10.4, 6.6)))
            pen.stroke(line(pt(18, 3.2), pt(13.6, 6.6)))
            var knot = line(pt(10, 4.4), pt(14, 4.4), pt(13.1, 8), pt(10.9, 8))
            knot.closeSubpath()
            pen.solid(knot)
            var tie = Path()
            tie.move(to: pt(10.9, 8))
            tie.addLine(to: pt(8.4, 16.4))
            tie.addLine(to: pt(12, 20.8))
            tie.addLine(to: pt(15.6, 16.4))
            tie.addLine(to: pt(13.1, 8))
            tie.closeSubpath()
            pen.soft(tie, opacity: 0.3)
            pen.stroke(tie)

        case .casual:
            // Sunglasses and a grin.
            face(&pen)
            pen.solid(rounded(6.2, 8.6, 5, 3.8, 1.6))
            pen.solid(rounded(12.8, 8.6, 5, 3.8, 1.6))
            pen.stroke(line(pt(11.2, 9.6), pt(12.8, 9.6)), width: 1.3)
            pen.stroke(curve(pt(8.6, 15.2), pt(15.4, 15.2), control: pt(12, 18.2)))

        case .positive:
            // A sun.
            pen.soft(circle(12, 12, 4.6))
            pen.stroke(circle(12, 12, 4.6))
            for index in 0..<8 {
                let a = Double(index) * .pi / 4
                pen.stroke(line(pt(12 + 7.4 * cos(a), 12 + 7.4 * sin(a)), pt(12 + 9.6 * cos(a), 12 + 9.6 * sin(a))))
            }

        case .worried:
            // Raised brows, small frown.
            face(&pen)
            pen.stroke(line(pt(7.2, 8.4), pt(10.2, 7.1)), width: 1.5)
            pen.stroke(line(pt(13.8, 7.1), pt(16.8, 8.4)), width: 1.5)
            pen.solid(circle(9, 11, 1.1))
            pen.solid(circle(15, 11, 1.1))
            pen.stroke(curve(pt(9, 16.6), pt(15, 16.6), control: pt(12, 14.4)))

        case .friendly:
            // Smiling eyes, big smile.
            face(&pen)
            pen.stroke(curve(pt(7.6, 11), pt(10.4, 11), control: pt(9, 8.8)))
            pen.stroke(curve(pt(13.6, 11), pt(16.4, 11), control: pt(15, 8.8)))
            var smile = Path()
            smile.move(to: pt(7.8, 13.8))
            smile.addQuadCurve(to: pt(16.2, 13.8), control: pt(12, 19.4))
            smile.closeSubpath()
            pen.solid(smile)

        case .relaxed:
            // Eyes closed, calm smile.
            face(&pen)
            pen.stroke(curve(pt(7.6, 10.4), pt(10.4, 10.4), control: pt(9, 12.2)))
            pen.stroke(curve(pt(13.6, 10.4), pt(16.4, 10.4), control: pt(15, 12.2)))
            pen.stroke(curve(pt(9.4, 15.2), pt(14.6, 15.2), control: pt(12, 17)))

        case .direct:
            // A target, hit dead center.
            pen.soft(circle(11, 13, 8.2))
            pen.stroke(circle(11, 13, 8.2))
            pen.stroke(circle(11, 13, 4.4))
            pen.solid(circle(11, 13, 1.6))
            pen.stroke(line(pt(11, 13), pt(19.6, 4.4)), width: 1.6)
            pen.stroke(line(pt(19.6, 4.4), pt(19.6, 7.6)), width: 1.6)
            pen.stroke(line(pt(19.6, 4.4), pt(16.4, 4.4)), width: 1.6)

        case .compose:
            // A page with a pen writing on it.
            let page = rounded(3.5, 3, 13, 18, 3.5)
            pen.soft(page)
            pen.stroke(page)
            pen.stroke(line(pt(6.8, 8), pt(13, 8)), width: 1.5, opacity: 0.55)
            pen.stroke(line(pt(6.8, 11.5), pt(11.5, 11.5)), width: 1.5, opacity: 0.55)
            var nib = Path()
            nib.move(to: pt(20.6, 8.4))
            nib.addLine(to: pt(12.4, 16.6))
            nib.addLine(to: pt(11.2, 19.8))
            nib.addLine(to: pt(14.4, 18.6))
            nib.addLine(to: pt(22.6, 10.4))
            nib.closeSubpath()
            pen.soft(nib, opacity: 0.35)
            pen.stroke(nib)

        case .flirty:
            // A wink and a smirk.
            face(&pen)
            pen.stroke(curve(pt(7.4, 10.8), pt(10.6, 10.8), control: pt(9, 9)))
            pen.solid(circle(15, 10.4, 1.2))
            pen.stroke(curve(pt(8.6, 14.6), pt(15.8, 13.8), control: pt(13, 17.8)))

        case .romantic:
            // A heart.
            let shape = heart(12, 12.6, 19)
            pen.soft(shape, opacity: 0.28)
            pen.stroke(shape)

        case .pickupLine:
            // A chat bubble with a heart in it.
            let chat = bubble(2.5, 3, 19, 13.5, tailRight: false)
            pen.soft(chat)
            pen.stroke(chat)
            pen.solid(heart(12, 9.9, 8.6))

        case .confident:
            // A bolt.
            var bolt = Path()
            bolt.move(to: pt(13.8, 2.6))
            bolt.addLine(to: pt(5.6, 13.6))
            bolt.addLine(to: pt(11.4, 13.6))
            bolt.addLine(to: pt(10.2, 21.4))
            bolt.addLine(to: pt(18.4, 10.2))
            bolt.addLine(to: pt(12.6, 10.2))
            bolt.closeSubpath()
            pen.soft(bolt, opacity: 0.3)
            pen.stroke(bolt)
        }
    }
}
