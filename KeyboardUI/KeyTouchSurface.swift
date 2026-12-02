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
//  • delete repeats while held; the space bar becomes a trackpad on a drag.
//

import SwiftUI
import UIKit

/// A key and where it sits in the key area.
struct KeyFrame {
    let key: KeyboardKey
    let rect: CGRect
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

    private struct ActiveTouch {
        let key: KeyboardKey
        let start: CGPoint
        var cursorMode = false
        var applied: CGFloat = 0
        /// Where the finger is now (for touch-and-hold on space).
        var lastX: CGFloat
    }

    /// Fingers that are down, in the order they landed.
    private var active: [(touch: ObjectIdentifier, info: ActiveTouch)] = []
    private var repeatTimer: Timer?
    private var repeatCount = 0
    private var spaceHoldTimer: Timer?
    private var lastPublished: (Set<String>, Bool) = ([], false)
    private let selection = UISelectionFeedbackGenerator()

    private let cursorThreshold: CGFloat = 10   // drag needed to start moving the cursor
    private let cursorStep: CGFloat = 7.5       // points per character, about as quick as iOS
    private let spaceHold: TimeInterval = 0.4   // touch and hold space: trackpad, like iOS

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches.sorted(by: { $0.timestamp < $1.timestamp }) {
            let point = touch.location(in: self)
            // Rollover: type what the fingers still down were pressing first
            // (before choosing this key, so its context includes them).
            commitHeldKeys()
            guard let key = resolveKey(at: point) else { continue }
            active.append((ObjectIdentifier(touch), ActiveTouch(key: key, start: point, lastX: point.x)))
            // The iOS key click (silent unless "Keyboard Clicks" is on).
            UIDevice.current.playInputClick()
            if key.kind == .delete {
                onKey?(.delete)
                startRepeatingDelete()
            }
            if key.kind == .space {
                selection.prepare()
                startSpaceHold(for: ObjectIdentifier(touch))
            }
        }
        publish()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let index = index(of: touch), active[index].info.key.kind == .space else { continue }
            var info = active[index].info
            info.lastX = touch.location(in: self).x
            let dx = info.lastX - info.start.x
            if !info.cursorMode, abs(dx) > cursorThreshold {
                spaceHoldTimer?.invalidate()
                info.cursorMode = true
                info.applied = dx > 0 ? cursorThreshold : -cursorThreshold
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
            default:
                onKey?(info.key.kind)
            }
        }
        publish()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        for touch in touches {
            guard let index = index(of: touch) else { continue }
            let kind = active.remove(at: index).info.key.kind
            if kind == .delete { stopRepeatingDelete() }
            if kind == .space { spaceHoldTimer?.invalidate() }
        }
        publish()
    }

    /// Types the letters (and spaces) of fingers still down, oldest first.
    /// Other keys (shift, 123, return…) wait for their finger to lift.
    private func commitHeldKeys() {
        active.removeAll { entry in
            switch entry.info.key.kind {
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
        let pressed = Set(active.map(\.info.key.id))
        let cursor = active.contains { $0.info.cursorMode }
        guard pressed != lastPublished.0 || cursor != lastPublished.1 else { return }
        lastPublished = (pressed, cursor)
        onPressedChange?(pressed, cursor)
    }
}
