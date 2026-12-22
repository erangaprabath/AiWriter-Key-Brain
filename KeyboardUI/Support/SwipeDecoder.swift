//
//  SwipeDecoder.swift
//  KeyboardUI (shared)
//
//  Swipe typing: turns the path a finger drew across the letter keys into
//  the likeliest English words. iOS gives keyboards nothing for this, so it
//  works the way published gesture keyboards do (SHARK², Gboard's early one):
//  • every word has an ideal path, the line through its keys' centres;
//  • words are kept only if they start near where the finger landed, end
//    near where it lifted, and every key of theirs lies near the path;
//  • the rest are compared by shape (both paths cut into the same number of
//    evenly spaced points; the mean distance between them, in key widths)
//    and by how common the word is (SwipeWordsData, most common first).
//  Only Foundation and CoreGraphics, so Scripts/swipe_words can test it on a Mac
//  (simulate.sh: made-up wobbly swipes for common words; ~92% right first time).
//

import CoreGraphics
import Foundation

nonisolated struct SwipeDecoder {
    /// The centre of each letter key, a–z, in the same space as the path.
    let keyCenters: [Character: CGPoint]
    /// A letter key's width, the unit for every distance.
    let keyWidth: CGFloat
    /// Words of the user's own to add (learned words), each counted as fairly common.
    var extraWords: [String] = []

    /// How far a word's key may be from the path, in key widths.
    var reach: CGFloat = 1.2
    /// How far its first and last keys may be from where the finger landed and lifted.
    var endReach: CGFloat = 1.3
    /// How tightly the shapes must match (spread, in key widths).
    var shapeSpread: Double = 0.42
    /// How much a common word counts against a better-matching rarer one.
    var frequencyWeight: Double = 0.35

    private static let samples = 32

    // MARK: Words

    /// The word list split once, with each word's rank, and indexed by its
    /// first and last letter (about 2 MB). Loaded on the first swipe or in the
    /// background when swipe typing is on, never with the keyboard.
    final class Lexicon: Sendable {
        struct Entry: Sendable {
            let word: String
            /// Its letters as 0–25, apostrophes dropped and doubled letters as
            /// one (the finger doesn't move for "ll").
            let keys: [UInt8]
            let rank: Int
        }
        /// By first letter × 26 + last letter.
        let byEnds: [[Entry]]

        init(words: [String]) {
            var byEnds = Array(repeating: [Entry](), count: 26 * 26)
            for (rank, word) in words.enumerated() {
                guard let entry = Self.entry(word, rank: rank) else { continue }
                byEnds[Self.ends(entry.keys.first!, entry.keys.last!)].append(entry)
            }
            self.byEnds = byEnds
        }

        static func entry(_ word: String, rank: Int) -> Entry? {
            var keys: [UInt8] = []
            for c in word.lowercased().utf8 where c != UInt8(ascii: "'") {
                guard (97...122).contains(c) else { return nil }
                if keys.last != c - 97 { keys.append(c - 97) }
            }
            guard keys.count >= 2 else { return nil }   // a one-key word is a tap
            return Entry(word: word, keys: keys, rank: rank)
        }

        static func ends(_ first: UInt8, _ last: UInt8) -> Int { Int(first) * 26 + Int(last) }

        static let english = Lexicon(words: SwipeWordsData.english.split(separator: " ").map(String.init))
    }

    // MARK: Decoding

    /// The likeliest words for the path, best first (at most `limit`).
    func words(for path: [CGPoint], lexicon: Lexicon = .english, limit: Int = 3) -> [String] {
        guard path.count >= 2, keyWidth > 0 else { return [] }
        let centers = (0..<26).map { keyCenters[Character(UnicodeScalar(97 + $0)!)] }
        guard !centers.contains(where: { $0 == nil }) else { return [] }   // not the a–z keys
        let input = Self.resample(path, count: Self.samples)
        let dense = Self.resample(path, count: max(Self.samples, Int(Self.length(path) / (keyWidth * 0.25))))

        // Keys near where the finger landed and lifted.
        let firsts = nearbyKeys(to: path.first!, centers)
        let lasts = nearbyKeys(to: path.last!, centers)
        var candidates: [Lexicon.Entry] = []
        for f in firsts { for l in lasts { candidates += lexicon.byEnds[Lexicon.ends(f, l)] } }
        // The user's own words, as if fairly common.
        for word in extraWords {
            if let entry = Lexicon.entry(word, rank: 2000),
               firsts.contains(entry.keys.first!), lasts.contains(entry.keys.last!) { candidates.append(entry) }
        }

        let pathLength = Self.length(path)
        var scored: [(word: String, score: Double)] = []
        var seen = Set<String>()
        for entry in candidates {
            guard seen.insert(entry.word.lowercased()).inserted else { continue }
            let ideal = entry.keys.map { centers[Int($0)]! }
            // A word whose path is far longer or shorter can't be it.
            let idealLength = Self.length(ideal)
            if pathLength < idealLength * 0.45 - keyWidth || pathLength > idealLength * 2.2 + keyWidth * 2 { continue }
            // Every key of the word must lie near the path.
            guard ideal.allSatisfy({ key in dense.contains { Self.distance($0, key) < keyWidth * reach } }) else { continue }

            let shaped = Self.resample(ideal, count: Self.samples)
            var total: CGFloat = 0
            for i in 0..<Self.samples { total += Self.distance(input[i], shaped[i]) }
            let shape = Double(total / CGFloat(Self.samples) / keyWidth)
            let score = -(shape * shape) / (2 * shapeSpread * shapeSpread)
                - frequencyWeight * log(Double(entry.rank) + 20)
            scored.append((entry.word, score))
        }
        return scored.sorted { $0.score > $1.score }.prefix(limit).map(\.word)
    }

    /// The letter keys within reach of a point, nearest first (four at most).
    private func nearbyKeys(to point: CGPoint, _ centers: [CGPoint?]) -> [UInt8] {
        centers.enumerated()
            .map { (UInt8($0.offset), Self.distance($0.element!, point)) }
            .filter { $0.1 < keyWidth * endReach }
            .sorted { $0.1 < $1.1 }
            .prefix(4)
            .map(\.0)
    }

    // MARK: Geometry

    static func distance(_ a: CGPoint, _ b: CGPoint) -> CGFloat { hypot(a.x - b.x, a.y - b.y) }

    static func length(_ points: [CGPoint]) -> CGFloat {
        zip(points, points.dropFirst()).reduce(0) { $0 + distance($1.0, $1.1) }
    }

    /// `count` points evenly spaced along the line through `points`.
    static func resample(_ points: [CGPoint], count: Int) -> [CGPoint] {
        guard let first = points.first else { return [] }
        let total = length(points)
        guard total > 0, count > 1 else { return Array(repeating: first, count: max(count, 1)) }
        let step = total / CGFloat(count - 1)
        var result = [first]
        var carried: CGFloat = 0   // distance walked since the last point placed
        for (a, b) in zip(points, points.dropFirst()) {
            let segment = distance(a, b)
            guard segment > 0 else { continue }
            var along = step - carried
            while along <= segment, result.count < count {
                let t = along / segment
                result.append(CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t))
                along += step
            }
            carried = segment - (along - step)
        }
        while result.count < count { result.append(points.last!) }
        return result
    }
}
