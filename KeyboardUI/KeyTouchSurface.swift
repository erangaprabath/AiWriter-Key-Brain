//
//  KeyTouchSurface.swift
//  KeyboardUI (shared)
//
//  One UIKit view over all the keys handles every touch, the way iOS's own
//  keyboard does. Per-key SwiftUI buttons dropped letters when typing fast:
//  a tap in the gap between keys did nothing, a tap that drifted off its key
//  was cancelled, and overlapping taps (the next finger down before the last
//  one lifts) weren't committed in order. Here:
//  • every touch goes to the nearest key, so the gaps count too;
//  • a letter is typed when its finger lifts, or straight away when the next
//    finger lands first (rollover), so fast typing stays in order;
//  • the key is the one under the finger when it landed, so drifting is fine;
//  • a tap near the edge of a letter or between letters goes to the letter
//    that's likelier to come next (LetterModel), like iOS's hidden key sizing;
//  • delete repeats while held; the space bar becomes a trackpad when held
//    (or dragged well along), while a quick tap that slides a little is a space;
//  • the margins around the keys count too (KeyboardKeysView's insets);
//  • with swipe typing on, a finger that slides from a letter more than about
//    a key's width draws a trail and, when it lifts, types the word its path
//    spells (SwipeDecoder) instead of a letter;
//  • holding a letter that has accents (French: e → é è ê ë) shows them in a
//    row above it; slide to one and lift to type it.
//

import SwiftUI
import UIKit

/// A key and where it sits in the key area.
struct KeyFrame {
    let key: KeyboardKey
    let rect: CGRect
}

/// The accents shown above a held letter: each option's cell (in the key
/// area's coordinates; the letter itself first, over its key) and the one
/// under the finger.
struct KeyAccentPopup: Equatable {
    let options: [String]
    let cells: [CGRect]
    var selected: Int
}

struct KeyTouchSurface: UIViewRepresentable {
    let frames: [KeyFrame]
    let onKey: (KeyKind) -> Void
    let onMoveCursor: (Int) -> Void
    var onDeleteWord: (() -> Void)? = nil
    /// Next-letter odds for near-miss taps (nil: nearest key only).
    var letterModel: LetterModel? = nil
    /// The text before the cursor, read only for near-miss taps.
    var context: () -> String = { "" }
    /// The keys being held (by id) and whether the space bar is a trackpad.
    let onPressedChange: (Set<String>, Bool) -> Void
    /// Swipe typing is on here (English letters).
    var swipes = false
    /// A finished swipe's likeliest words, best first.
    var onSwipe: ([String]) -> Void = { _ in }
    /// The trail's colour.
    var trailColor: UIColor = .systemBlue
    /// Letters with accents to show when held, by lowercase key.
    var accents: [String: [String]] = [:]
    /// The accent row to draw (nil: none showing).
    var onAccentsChange: (KeyAccentPopup?) -> Void = { _ in }

    func makeUIView(context: Context) -> KeyTouchView {
        let view = KeyTouchView()
        view.isMultipleTouchEnabled = true
        view.backgroundColor = .clear
        view.isAccessibilityElement = false
        configure(view)
        return view
    }

    func updateUIView(_ view: KeyTouchView, context: Context) {
        configure(view)
    }

    private func configure(_ view: KeyTouchView) {
        view.frames = frames
        view.onKey = onKey
        view.onMoveCursor = onMoveCursor
        view.onDeleteWord = onDeleteWord
        view.letterModel = letterModel
        view.context = context
        view.onPressedChange = onPressedChange
        view.swipes = swipes
        view.onSwipe = onSwipe
        view.trailColor = trailColor
        view.accents = accents
        view.onAccentsChange = onAccentsChange
    }
}

final class KeyTouchView: UIView {
    var frames: [KeyFrame] = []
    var onKey: ((KeyKind) -> Void)?
    var onMoveCursor: ((Int) -> Void)?
    var onDeleteWord: (() -> Void)?
    var letterModel: LetterModel?
    var context: (() -> String)?
    var onPressedChange: ((Set<String>, Bool) -> Void)?
    var swipes = false
    var onSwipe: (([String]) -> Void)?
    var trailColor: UIColor = .systemBlue {
        didSet { trail.strokeColor = trailColor.withAlphaComponent(0.55).cgColor }
    }
    var accents: [String: [String]] = [:]
    var onAccentsChange: ((KeyAccentPopup?) -> Void)?

    private struct ActiveTouch {
        let key: KeyboardKey
        let start: CGPoint
        /// When the finger landed (UITouch timestamps).
        let startTime: TimeInterval
        var cursorMode = false
        var applied: CGFloat = 0
        /// Where the finger is now (for touch-and-hold on space).
        var lastX: CGFloat
        /// Where a letter's finger has been (for swipe typing).
        var path: [CGPoint] = []
        var swiping = false
        /// Held long enough to show its accents (the finger picks one).
        var accentPopup: KeyAccentPopup?
    }

    /// Fingers that are down, in the order they landed.
    private var active: [(touch: ObjectIdentifier, info: ActiveTouch)] = []
    private var repeatTimer: Timer?
    private var repeatCount = 0
    private var spaceHoldTimer: Timer?
    private var accentTimer: Timer?
    private var lastPublished: (Set<String>, Bool) = ([], false)
    private let selection = UISelectionFeedbackGenerator()
    /// A light tap the moment a finger lands on a key, like the iPhone
    /// keyboard's Haptic setting (Settings › Keyboard › Key taps). iOS plays
    /// it only with Full Access.
    private let keyTap = UIImpactFeedbackGenerator(style: .light)
    static var playsKeyTaps = true

    private let cursorThreshold: CGFloat = 10   // drag needed to start moving the cursor
    /// Fast typing: thumbs slide a little as they tap space. In a quick tap
    /// only a long drag means the trackpad; otherwise it's a space.
    private let quickTap: TimeInterval = 0.25
    private let quickTapCursorThreshold: CGFloat = 40
    private let cursorStep: CGFloat = 7.5       // points per character, about as quick as iOS
    private let spaceHold: TimeInterval = 0.4   // touch and hold space: trackpad, like iOS
    private let accentHold: TimeInterval = 0.4  // touch and hold a letter: its accents, like iOS

    /// The swipe's trail, drawn over the keys while the finger moves.
    private lazy var trail: CAShapeLayer = {
        let trail = CAShapeLayer()
        trail.fillColor = nil
        trail.strokeColor = trailColor.withAlphaComponent(0.55).cgColor
        trail.lineWidth = 7
        trail.lineCap = .round
        trail.lineJoin = .round
        layer.addSublayer(trail)
        return trail
    }()

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let point = touch.location(in: self)
            // Another finger during a swipe or while picking an accent is
            // ignored (it would end it as a letter).
            if active.contains(where: { $0.info.swiping || $0.info.accentPopup != nil }) { continue }
            // Rollover: type what the fingers still down were pressing first
            // (before choosing this key, so its context includes them).
            commitHeldKeys()
            guard let key = resolveKey(at: point) else { continue }
            active.append((ObjectIdentifier(touch), ActiveTouch(key: key, start: point, startTime: touch.timestamp,
                                                                lastX: point.x, path: [point])))
            // The iOS key click (silent unless "Keyboard Clicks" is on).
            UIDevice.current.playInputClick()
            if Self.playsKeyTaps {
                keyTap.impactOccurred(intensity: 0.7)
                keyTap.prepare()   // ready for the next key, with no delay
            }
            if key.kind == .delete {
                onKey?(.delete)
                startRepeatingDelete()
            }
            if key.kind == .space {
                selection.prepare()
                startSpaceHold(for: ObjectIdentifier(touch))
            }
            if accentOptions(for: key) != nil {
                selection.prepare()
                startAccentHold(for: ObjectIdentifier(touch))
            }
        }
        publish()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let index = index(of: touch) else { continue }
            if case .character = active[index].info.key.kind {
                if active[index].info.accentPopup != nil {
                    pickAccent(at: touch.location(in: self).x, index: index)
                } else {
                    followSwipe(touch, at: index, event: event)
                }
                continue
            }
            guard active[index].info.key.kind == .space else { continue }
            var info = active[index].info
            info.lastX = touch.location(in: self).x
            let dx = info.lastX - info.start.x
            let threshold = touch.timestamp - info.startTime < quickTap ? quickTapCursorThreshold : cursorThreshold
            if !info.cursorMode, abs(dx) > threshold {
                spaceHoldTimer?.invalidate()
                info.cursorMode = true
                info.applied = dx > 0 ? threshold : -threshold   // start from here, no jump
                selection.selectionChanged()
            }
            if info.cursorMode {
                let steps = Int((dx - info.applied) / cursorStep)
                if steps != 0 {
                    onMoveCursor?(steps)
                    info.applied += CGFloat(steps) * cursorStep
                }
            }
            active[index].info = info
        }
        publish()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            guard let index = index(of: touch) else { continue }
            let info = active.remove(at: index).info
            switch info.key.kind {
            case .delete:
                stopRepeatingDelete()
            case .space:
                spaceHoldTimer?.invalidate()
                if !info.cursorMode { onKey?(.space) }
            case .character where info.accentPopup != nil:
                let popup = info.accentPopup!
                onAccentsChange?(nil)
                onKey?(.character(popup.options[popup.selected]))
            case .character where info.swiping:
                endSwipe(info.path + [touch.location(in: self)])
            default:
                onKey?(info.key.kind)
            }
        }
        publish()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let index = index(of: touch) else { continue }
            let info = active.remove(at: index).info
            let kind = info.key.kind
            if info.swiping { clearTrail() }
            if info.accentPopup != nil { onAccentsChange?(nil) }
            if kind == .delete { stopRepeatingDelete() }
            if kind == .space { spaceHoldTimer?.invalidate() }
        }
        publish()
    }

    // MARK: Swipe typing

    /// Records a letter's finger and turns it into a swipe once it has slid
    /// about a key's width (alone on the keys: fast two-thumb typing is taps).
    private func followSwipe(_ touch: UITouch, at index: Int, event: UIEvent?) {
        guard swipes else { return }
        var info = active[index].info
        // Every point UIKit saw, not just the latest (fast swipes skip keys otherwise).
        for sample in event?.coalescedTouches(for: touch) ?? [touch] {
            info.path.append(sample.location(in: self))
        }
        if !info.swiping, active.count == 1, let width = letterKeyWidth,
           SwipeDecoder.distance(info.start, touch.location(in: self)) > max(width * 0.9, 26) {
            info.swiping = true
            keyTap.prepare()
        }
        active[index].info = info
        if info.swiping { drawTrail(info.path) }
    }

    private func endSwipe(_ path: [CGPoint]) {
        clearTrail()
        guard let width = letterKeyWidth else { return }
        var centers: [Character: CGPoint] = [:]
        for frame in frames {
            if case .character(let letter) = frame.key.kind, letter.count == 1, let c = letter.lowercased().first {
                centers[c] = CGPoint(x: frame.rect.midX, y: frame.rect.midY)
            }
        }
        var decoder = SwipeDecoder(keyCenters: centers, keyWidth: width)
        decoder.extraWords = LearnedWords.shared.frequentWords()
        let words = decoder.words(for: path)
        if !words.isEmpty, Self.playsKeyTaps { keyTap.impactOccurred(intensity: 0.7) }
        onSwipe?(words)
    }

    /// A letter key's width (nil if no letter keys are showing).
    private var letterKeyWidth: CGFloat? {
        frames.first { if case .character = $0.key.kind { return true } else { return false } }?.rect.width
    }

    private func drawTrail(_ path: [CGPoint]) {
        // The last 60 points: a fading tail, like other swipe keyboards.
        let tail = path.suffix(60)
        let line = UIBezierPath()
        line.move(to: tail.first!)
        for point in tail.dropFirst() { line.addLine(to: point) }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        trail.opacity = 1
        trail.path = line.cgPath
        CATransaction.commit()
    }

    private func clearTrail() {
        trail.opacity = 0   // fades out (the layer's own animation)
    }

    /// Types the letters (and spaces) of fingers still down, oldest first.
    /// Other keys (shift, 123, return…) wait for their finger to lift.
    private func commitHeldKeys() {
        active.removeAll { entry in
            switch entry.info.key.kind {
            case .character where entry.info.swiping || entry.info.accentPopup != nil:
                return false
            case .character:
                onKey?(entry.info.key.kind)
                return true
            case .space where !entry.info.cursorMode:
                onKey?(.space)
                return true
            default:
                return false
            }
        }
    }

    private func index(of touch: UITouch) -> Int? {
        let id = ObjectIdentifier(touch)
        return active.firstIndex { $0.touch == id }
    }

    // MARK: Choosing the key

    /// How much the next-letter odds count against distance. Tuned with
    /// Scripts/letter_model (simulated fast typing): about half the wrong
    /// letters, while rarely changing a tap that was right.
    private let languageWeight = 0.4

    /// The nearest key, except that a tap near a letter's edge or in a gap
    /// goes to the likeliest nearby letter: distance from each key's center
    /// (as a bell curve) plus how likely that letter is to come next.
    private func resolveKey(at point: CGPoint) -> KeyboardKey? {
        guard let nearest = nearestKey(to: point) else { return nil }
        guard let model = letterModel, case .character(let letter) = nearest.kind,
              model.logProbability(of: letter, context: (0, 0)) != nil,
              let rect = frames.first(where: { $0.key.id == nearest.id })?.rect else { return nearest }
        // A clear hit in the middle of a key always types that key.
        if rect.insetBy(dx: rect.width * 0.22, dy: rect.height * 0.2).contains(point) { return nearest }

        let context = LetterModel.context(from: self.context?() ?? "")
        let spreadX = rect.width * 0.5, spreadY = rect.height * 0.5
        var best = nearest, bestScore = -Double.infinity
        for frame in frames {
            guard case .character(let candidate) = frame.key.kind,
                  let logP = model.logProbability(of: candidate, context: context) else { continue }
            let dx = Double(point.x - frame.rect.midX), dy = Double(point.y - frame.rect.midY)
            guard abs(dx) <= rect.width * 1.6, abs(dy) <= rect.height * 1.6 else { continue }
            let touch = -(dx * dx / (2 * spreadX * spreadX) + dy * dy / (2 * spreadY * spreadY))
            let score = touch + languageWeight * max(logP, -8)
            if score > bestScore { best = frame.key; bestScore = score }
        }
        return best
    }

    /// The row whose keys are closest vertically, then the closest key in it,
    /// so a touch in a gap or at an edge still types something.
    private func nearestKey(to point: CGPoint) -> KeyboardKey? {
        guard !frames.isEmpty else { return nil }
        func distance(_ value: CGFloat, _ low: CGFloat, _ high: CGFloat) -> CGFloat {
            value < low ? low - value : (value > high ? value - high : 0)
        }
        let rowY = frames.min { distance(point.y, $0.rect.minY, $0.rect.maxY) < distance(point.y, $1.rect.minY, $1.rect.maxY) }!.rect.midY
        return frames
            .filter { $0.rect.midY == rowY }
            .min { distance(point.x, $0.rect.minX, $0.rect.maxX) < distance(point.x, $1.rect.minX, $1.rect.maxX) }?
            .key
    }

    // MARK: Space trackpad

    /// Holding space without moving turns the keyboard into a trackpad.
    private func startSpaceHold(for touch: ObjectIdentifier) {
        spaceHoldTimer?.invalidate()
        let timer = Timer(timeInterval: spaceHold, repeats: false) { [weak self] _ in
            guard let self, let index = self.active.firstIndex(where: { $0.touch == touch }),
                  !self.active[index].info.cursorMode else { return }
            var info = self.active[index].info
            info.cursorMode = true
            info.applied = info.lastX - info.start.x   // start from here, no jump
            self.active[index].info = info
            self.selection.selectionChanged()
            self.publish()
        }
        RunLoop.main.add(timer, forMode: .common)
        spaceHoldTimer = timer
    }

    // MARK: Accents

    /// The held letter's accents (nil: it has none, or swiping is on here).
    private func accentOptions(for key: KeyboardKey) -> [String]? {
        guard !swipes, case .character(let letter) = key.kind else { return nil }
        return accents[letter.lowercased()]
    }

    /// Holding a letter that has accents shows them, the letter itself
    /// over its key and the rest beside it (to the left near the right edge).
    private func startAccentHold(for touch: ObjectIdentifier) {
        accentTimer?.invalidate()
        let timer = Timer(timeInterval: accentHold, repeats: false) { [weak self] _ in
            guard let self, let index = self.active.firstIndex(where: { $0.touch == touch }),
                  !self.active[index].info.swiping,
                  let options = self.accentOptions(for: self.active[index].info.key),
                  let rect = self.frames.first(where: { $0.key.id == self.active[index].info.key.id })?.rect
            else { return }
            let width = rect.width, height = rect.height + 4
            let y = rect.minY - height - 8
            let fitsRight = rect.minX + width * CGFloat(options.count) <= self.bounds.width
            let cells = options.indices.map { i in
                CGRect(x: rect.minX + (fitsRight ? 1 : -1) * width * CGFloat(i), y: y, width: width, height: height)
            }
            let popup = KeyAccentPopup(options: options, cells: cells, selected: 0)
            self.active[index].info.accentPopup = popup
            self.selection.selectionChanged()
            self.onAccentsChange?(popup)
            self.publish()   // the key's own preview gives way to the row
        }
        RunLoop.main.add(timer, forMode: .common)
        accentTimer = timer
    }

    /// The accent under the finger (the nearest end when it's past the row).
    private func pickAccent(at x: CGFloat, index: Int) {
        guard var popup = active[index].info.accentPopup else { return }
        let nearest = popup.cells.indices.min { abs(popup.cells[$0].midX - x) < abs(popup.cells[$1].midX - x) } ?? 0
        guard nearest != popup.selected else { return }
        popup.selected = nearest
        active[index].info.accentPopup = popup
        selection.selectionChanged()
        onAccentsChange?(popup)
    }

    // MARK: Delete repeat

    private func startRepeatingDelete() {
        stopRepeatingDelete()
        // Like iOS: a short wait, quick letters, then whole words after ~1 s.
        let timer = Timer(timeInterval: 0.35, repeats: false) { [weak self] _ in
            guard let self else { return }
            self.repeatCount = 0
            let repeating = Timer(timeInterval: 0.06, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.repeatCount += 1
                if self.repeatCount > 16 {
                    if self.repeatCount % 3 == 0 { self.onDeleteWord?() }
                } else {
                    self.onKey?(.delete)
                }
            }
            RunLoop.main.add(repeating, forMode: .common)
            self.repeatTimer = repeating
            self.onKey?(.delete)
        }
        RunLoop.main.add(timer, forMode: .common)
        repeatTimer = timer
    }

    private func stopRepeatingDelete() {
        repeatTimer?.invalidate()
        repeatTimer = nil
    }

    // MARK: Pressed state

    /// Tells SwiftUI which keys to draw pressed, only when that changes.
    private func publish() {
        // A swipe shows its trail and a held letter its accents, not a key preview.
        let pressed = Set(active.filter { !$0.info.swiping && $0.info.accentPopup == nil }.map(\.info.key.id))
        let cursor = active.contains { $0.info.cursorMode }
        guard pressed != lastPublished.0 || cursor != lastPublished.1 else { return }
        lastPublished = (pressed, cursor)
        onPressedChange?(pressed, cursor)
    }
}
