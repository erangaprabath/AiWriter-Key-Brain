//
//  KivoFace.swift
//  KeyboardUI
//
//  The key character in the keyboard. A keyboard has too little memory for
//  live 3D, so its movements are filmed from the app's 3D character
//  (Scripts/key_character_film) and played here as small pictures.
//

import SwiftUI

struct KivoFace: View {
    enum Mood: String {
        /// Presses itself up and down and looks around while the AI works.
        case work
        /// Jumps, spins and grins.
        case done
        /// Shakes its head with a frown.
        case oops

        var frames: Int {
            switch self {
            case .work: return 24
            case .done: return 32
            case .oops: return 28
            }
        }

        var seconds: Double {
            switch self {
            case .work: return 1
            case .done: return 1.6
            case .oops: return 1.4
            }
        }

        var repeats: Bool { self == .work }

        /// Shown when Reduce Motion is on.
        var stillFrame: Int {
            switch self {
            case .work: return 0
            case .done: return 24
            case .oops: return 27
            }
        }
    }

    let mood: Mood
    var size: CGFloat = 40

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date.now
    @State private var hasEnded = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 24, paused: reduceMotion || hasEnded)) { context in
            if let frame = KivoFilm.frame(frame(at: context.date), of: mood) {
                Image(decorative: frame, scale: 1).resizable().interpolation(.high)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task(id: mood) {
            start = .now
            hasEnded = false
            guard !mood.repeats else { return }
            try? await Task.sleep(for: .seconds(mood.seconds))
            if !Task.isCancelled { hasEnded = true }
        }
    }

    private func frame(at date: Date) -> Int {
        if reduceMotion { return mood.stillFrame }
        if hasEnded { return mood.frames - 1 }
        let index = Int(max(date.timeIntervalSince(start), 0) / mood.seconds * Double(mood.frames))
        return mood.repeats ? index % mood.frames : min(index, mood.frames - 1)
    }
}

/// Cuts single frames out of a mood's sheet. Only the last mood's sheet
/// stays in memory (under 3 MB).
@MainActor
private enum KivoFilm {
    private static let side = 144
    private static let columns = 8
    private static var sheet: (mood: KivoFace.Mood, pixels: CGImage)?

    static func frame(_ index: Int, of mood: KivoFace.Mood) -> CGImage? {
        if sheet?.mood != mood {
            sheet = IconImages.pixels("kivo.\(mood.rawValue)").map { (mood, $0) }
        }
        return sheet?.pixels.cropping(to: CGRect(x: index % columns * side, y: index / columns * side,
                                                 width: side, height: side))
    }
}

#Preview {
    HStack {
        KivoFace(mood: .work)
        KivoFace(mood: .done)
        KivoFace(mood: .oops)
    }
}
