//
//  KeyCharacterView.swift
//  AiWriter — Features/KeyCharacter
//
//  The key character on a screen. App only: the keyboard has too little
//  memory for 3D. It draws 30 times a second while it moves and not at all
//  while it rests; with Reduce Motion it stands still.
//

import SwiftUI
import SceneKit
import os

struct KeyCharacterView: View {
    let mood: KeyMood
    /// Change it to play the same mood again (or, while reading, to go on).
    var beat: Int = 0
    var size: CGFloat
    /// Called once, when the character is really on screen (the first drawing
    /// takes a moment after the app starts).
    var onDrawn: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        KeyCharacterSceneView(mood: mood, beat: beat, isStill: reduceMotion, onDrawn: onDrawn)
            .frame(width: size, height: size)
            .background(alignment: .bottom) {
                Ellipse()
                    .fill(RadialGradient(colors: [Color(hex: 0x3E2496, alpha: 0.36), Color(hex: 0x3E2496, alpha: 0)],
                                         center: .center, startRadius: 0, endRadius: size * 0.36))
                    .frame(width: size * 0.72, height: size * 0.72)
                    .scaleEffect(y: 0.2)
                    .offset(y: size * 0.245)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private struct KeyCharacterSceneView: UIViewRepresentable {
    let mood: KeyMood
    let beat: Int
    let isStill: Bool
    let onDrawn: (() -> Void)?

    func makeCoordinator() -> KeyCharacterAnimator { KeyCharacterAnimator() }

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView()
        view.backgroundColor = .clear
        view.isOpaque = false
        view.antialiasingMode = .multisampling4X
        view.preferredFramesPerSecond = 30
        view.isUserInteractionEnabled = false
        view.scene = context.coordinator.character.scene
        view.pointOfView = context.coordinator.character.camera
        if let onDrawn {
            let firstDrawing = FirstDrawing(action: onDrawn)
            context.coordinator.firstDrawing = firstDrawing
            view.delegate = firstDrawing
        }
        context.coordinator.start()
        return view
    }

    func updateUIView(_ view: SCNView, context: Context) {
        context.coordinator.show(mood, beat: beat, isStill: isStill)
    }

    static func dismantleUIView(_ view: SCNView, coordinator: KeyCharacterAnimator) {
        coordinator.stop()
    }
}

/// Plays the moods on the character.
@MainActor
final class KeyCharacterAnimator: NSObject {

    let character = KeyCharacterScene()
    /// Kept here because the 3D view doesn't hold on to its delegate.
    var firstDrawing: FirstDrawing?

    private var link: CADisplayLink?
    private var mood = KeyMood.idle
    private var requested: KeyMood?
    private var beat = 0
    private var isStill = false
    private var startedAt = CACurrentMediaTime()
    private var lastLoop: Int?
    private var pose = KeyCharacterPose()
    private var previousPose = KeyCharacterPose()

    /// Seconds of standing still between two idle loops (nothing is drawn).
    private static let rest = 2.5
    private static let blend = 0.18

    func start() {
        // The link holds on to its target, so it gets a stand-in.
        let link = CADisplayLink(target: DisplayLinkTarget { [weak self] in self?.tick() }, selector: #selector(DisplayLinkTarget.fire))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    func show(_ mood: KeyMood, beat: Int, isStill: Bool) {
        self.isStill = isStill
        link?.isPaused = isStill
        defer { requested = mood; self.beat = beat }
        if isStill {
            character.apply(KeyCharacterPose(mood, at: mood.stillTime))
            return
        }
        if requested == mood, beat == self.beat { return }
        if mood == .read, self.mood == .read {
            // Still typing: keep reading instead of starting over.
            lastLoop = currentLoop + 2
            return
        }
        play(mood)
    }

    private var currentLoop: Int { Int((CACurrentMediaTime() - startedAt) / mood.duration) }

    private func play(_ mood: KeyMood) {
        previousPose = pose
        // A full spin ends where it began.
        previousPose.turn = remainder(previousPose.turn, 2 * .pi)
        self.mood = mood
        lastLoop = mood.loops
        startedAt = CACurrentMediaTime()
    }

    private func tick() {
        let elapsed = CACurrentMediaTime() - startedAt
        if let lastLoop, elapsed >= Double(lastLoop) * mood.duration {
            play(.idle)
            return
        }
        var time = elapsed
        if mood == .idle {
            time = elapsed.truncatingRemainder(dividingBy: mood.duration + Self.rest)
            if time >= mood.duration { return }
        }
        pose = KeyCharacterPose(mood, at: time.truncatingRemainder(dividingBy: mood.duration) / mood.duration)
        if elapsed < Self.blend {
            pose = .mix(previousPose, pose, elapsed / Self.blend)
        }
        character.apply(pose)
    }
}

/// Tells once that the 3D view has drawn. SceneKit calls it off the main thread.
final class FirstDrawing: NSObject, SCNSceneRendererDelegate {
    private let action: @MainActor () -> Void
    private let hasDrawn = OSAllocatedUnfairLock(initialState: false)

    init(action: @escaping @MainActor () -> Void) { self.action = action }

    func renderer(_ renderer: SCNSceneRenderer, didRenderScene scene: SCNScene, atTime time: TimeInterval) {
        let isFirst = hasDrawn.withLock { done in
            defer { done = true }
            return !done
        }
        guard isFirst else { return }
        Task { @MainActor [action] in action() }
    }
}

private final class DisplayLinkTarget: NSObject {
    private let action: @MainActor () -> Void

    init(action: @escaping @MainActor () -> Void) { self.action = action }

    @MainActor @objc func fire() { action() }
}

#Preview {
    VStack {
        KeyCharacterView(mood: .hello, size: 240)
        KeyCharacterView(mood: .work, size: 120)
    }
}
