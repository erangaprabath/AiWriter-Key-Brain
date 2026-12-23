//
//  KeyCharacterPose.swift
//  AiWriter — Features/KeyCharacter
//
//  How the key character moves: each mood is a short loop, worked out from
//  the time inside it (0...1).
//

import Foundation

enum KeyMood: Equatable {
    /// Looks around and blinks.
    case idle
    /// Hops, then wiggles.
    case hello
    /// Its eyes follow the words.
    case read
    /// Presses itself up and down while the AI works.
    case work
    /// Jumps and spins.
    case done
    /// Shakes its head.
    case oops
    /// Stands still and looks at you (splash).
    case ready
    /// Held down by a finger (splash).
    case pressed
    /// Let go: jumps up with a grin (splash).
    case pop

    /// Seconds for one loop.
    var duration: Double {
        switch self {
        case .idle:  return 3
        case .hello: return 2.2
        case .read:  return 1.8
        case .work:  return 1
        case .done:  return 1.6
        case .oops:  return 1.4
        case .ready, .pressed, .pop: return 1
        }
    }

    /// Loops before it goes back to idle; nil keeps going.
    var loops: Int? {
        switch self {
        case .idle, .work, .ready, .pressed: return nil
        case .hello, .read, .oops: return 2
        case .done, .pop: return 1
        }
    }

    /// The moment shown when Reduce Motion is on.
    var stillTime: Double {
        switch self {
        case .hello: return 0.8
        case .done:  return 0.85
        case .read:  return 0.22
        case .oops:  return 0.4
        case .pop:   return 0.9
        case .idle, .work, .ready, .pressed: return 0
        }
    }
}

struct KeyCharacterPose {
    enum Mouth { case smile, grin, small, frown }

    var height = 0.0        // off the ground
    var squash = 1.0
    var turn = -0.16
    var lean = 0.0
    var nod = 0.0
    var gazeX = 0.0
    var gazeY = 0.0
    var eyesOpen = 1.0
    var eyeSize = 1.0
    var press = 0.0         // how far the cap is pushed down
    var isJoyful = false
    var mouth = Mouth.smile

    init() {}

    init(_ mood: KeyMood, at t: Double) {
        let tau = 2 * Double.pi
        let wave = sin(t * tau)
        switch mood {
        case .idle:
            let left = Self.ease(t, 0.18, 0.26) - Self.ease(t, 0.46, 0.54)
            let right = Self.ease(t, 0.58, 0.66) - Self.ease(t, 0.84, 0.92)
            squash = 1 + 0.016 * sin(2 * t * tau)
            gazeX = 0.085 * (right - left)
            gazeY = 0.01
            turn += 0.24 * right - 0.2 * left
            eyesOpen = 1 - max(Self.bump(t, 0.12, 0.035), Self.bump(t, 0.56, 0.035))
        case .hello:
            let hop = Self.hop(t, 0.12, 0.36) + 0.55 * Self.hop(t, 0.42, 0.6)
            height = 0.42 * hop
            squash = 1 - 0.15 * Self.bump(t, 0.08, 0.07) + 0.08 * hop * Self.bump(t, 0.24, 0.16)
            squash -= 0.14 * Self.bump(t, 0.39, 0.05) + 0.08 * Self.bump(t, 0.63, 0.05)
            let wiggles = Self.ease(t, 0.66, 0.74) - Self.ease(t, 0.92, 1)
            lean = 0.13 * sin((t - 0.66) / 0.34 * 2 * tau) * wiggles
            mouth = t > 0.08 && t < 0.92 ? .grin : .smile
            isJoyful = t > 0.66 && t < 0.92
            turn += 0.16 * Self.bump(t, 0.4, 0.4)
        case .read:
            // Two lines: across, back, across, back.
            let half = t < 0.5 ? t / 0.5 : (t - 0.5) / 0.5
            let along = half < 0.9 ? half / 0.9 : 1 - (half - 0.9) / 0.1
            gazeX = -0.09 + 0.18 * along
            gazeY = -0.085
            nod = 0.1
            turn = -0.12 + 0.24 * along
            squash = 1 + 0.01 * wave
        case .work:
            let push = Self.bump(t, 0.25, 0.2) + Self.bump(t, 0.75, 0.2)
            squash = 1 - 0.13 * push
            press = 0.1 * push
            gazeY = 0.075
            gazeX = 0.06 * wave
            turn = 0.08 * wave
            mouth = .small
        case .done:
            height = 0.62 * Self.hop(t, 0.16, 0.6)
            squash = 1 - 0.2 * Self.bump(t, 0.1, 0.09) + 0.1 * Self.bump(t, 0.24, 0.1)
            squash += 0.05 * Self.bump(t, 0.76, 0.06) - 0.17 * Self.bump(t, 0.65, 0.07)
            turn += tau * Self.ease(t, 0.18, 0.58)
            isJoyful = t > 0.06 && t < 0.94
            mouth = isJoyful ? .grin : .smile
        case .oops:
            let amount = Self.ease(t, 0.05, 0.15) - Self.ease(t, 0.75, 0.95)
            turn += 0.34 * sin(t * 4 * tau) * amount * (1 - t * 0.6)
            mouth = .frown
            eyeSize = 1 + 0.1 * amount
            gazeY = -0.03
            squash = 1 - 0.05 * amount
            lean = 0.06 * amount
        case .ready:
            gazeY = 0.02
        case .pressed:
            squash = 0.74
            press = 0.14
            eyesOpen = 0.2
            mouth = .small
        case .pop:
            height = 0.5 * Self.hop(t, 0, 0.46)
            squash = 1 + 0.14 * Self.bump(t, 0.12, 0.14) - 0.16 * Self.bump(t, 0.51, 0.08)
            squash += 0.04 * Self.bump(t, 0.64, 0.07)
            isJoyful = true
            mouth = .grin
        }
    }

    /// Between two poses, so a new mood never jumps in.
    static func mix(_ a: KeyCharacterPose, _ b: KeyCharacterPose, _ t: Double) -> KeyCharacterPose {
        var pose = b
        func blend(_ path: WritableKeyPath<KeyCharacterPose, Double>) {
            pose[keyPath: path] = a[keyPath: path] + (b[keyPath: path] - a[keyPath: path]) * t
        }
        [\.height, \.squash, \.turn, \.lean, \.nod, \.gazeX, \.gazeY, \.eyesOpen, \.eyeSize, \.press].forEach(blend)
        return pose
    }

    private static func bump(_ t: Double, _ center: Double, _ width: Double) -> Double {
        let x = abs(t - center) / width
        return x < 1 ? 0.5 + 0.5 * cos(x * .pi) : 0
    }

    private static func ease(_ t: Double, _ from: Double, _ to: Double) -> Double {
        let x = min(max((t - from) / (to - from), 0), 1)
        return x * x * (3 - 2 * x)
    }

    private static func hop(_ t: Double, _ from: Double, _ to: Double) -> Double {
        let x = (t - from) / (to - from)
        return x > 0 && x < 1 ? 4 * x * (1 - x) : 0
    }
}
