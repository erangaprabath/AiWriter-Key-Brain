// Tests SwipeDecoder with made-up swipes: for common words, a path through
// each key's centre, moved by a random amount per key (a finger never hits
// centres), with the corners rounded off (fingers curve) and a little shake.
// Reports how often the word is the first guess, and in the top 3.
//
// usage: Scripts/swipe_words/simulate.sh [spread in key widths, default 0.3]

import CoreGraphics
import Foundation

// The letter keys as KeyboardKeysView lays them out on a 393-point iPhone.
func layout(width: CGFloat = 393) -> (centers: [Character: CGPoint], keyWidth: CGFloat) {
    let rows: [(keys: [(String, Double)], inset: Double)] = [
        ("qwertyuiop".map { (String($0), 1.0) }, 0),
        ("asdfghjkl".map { (String($0), 1.0) }, 0.5),
        ([("⇧", 1.35)] + "zxcvbnm".map { (String($0), 1.0) } + [("⌫", 1.35)], 0),
    ]
    var centers: [Character: CGPoint] = [:]
    var keyWidth: CGFloat = 0
    for (r, row) in rows.enumerated() {
        let weights = row.keys.map(\.1).reduce(0, +) + row.inset * 2
        let unit = (width - CGFloat(row.keys.count - 1) * 6) / CGFloat(weights)
        var x = unit * CGFloat(row.inset)
        let y = CGFloat(r) * (42 + 11) + 21
        for (key, weight) in row.keys {
            let w = unit * CGFloat(weight)
            if key.count == 1, let c = key.first, c.isLetter { centers[c] = CGPoint(x: x + w / 2, y: y); keyWidth = unit }
            x += w + 6
        }
    }
    return (centers, keyWidth)
}

struct Rng { var s: UInt64; mutating func next() -> Double { s = s &* 6364136223846793005 &+ 1442695040888963407; return Double(s >> 11) / Double(1 << 53) }
    mutating func gauss() -> Double { sqrt(-2 * log(max(next(), 1e-12))) * cos(2 * .pi * next()) } }

func swipe(_ word: String, _ centers: [Character: CGPoint], _ kw: CGFloat, spread: Double, rng: inout Rng) -> [CGPoint] {
    var targets: [CGPoint] = []
    for c in word.lowercased() where c.isLetter {
        let p = centers[c]!
        if let last = targets.last, SwipeDecoder.distance(last, p) < 1 { continue }
        targets.append(CGPoint(x: p.x + CGFloat(rng.gauss() * spread) * kw, y: p.y + CGFloat(rng.gauss() * spread * 0.8) * kw))
    }
    // Every 3 points along, then corners rounded (moving average of 9) and shaken.
    let n = max(Int(SwipeDecoder.length(targets) / 3), 2)
    let raw = SwipeDecoder.resample(targets, count: n)
    var smooth: [CGPoint] = []
    for i in raw.indices {
        let lo = max(0, i - 4), hi = min(raw.count - 1, i + 4)
        let s = raw[lo...hi]
        smooth.append(CGPoint(x: s.map(\.x).reduce(0, +) / CGFloat(s.count) + CGFloat(rng.gauss()),
                              y: s.map(\.y).reduce(0, +) / CGFloat(s.count) + CGFloat(rng.gauss())))
    }
    smooth[0] = raw[0]; smooth[smooth.count - 1] = raw[raw.count - 1]
    return smooth
}

let spread = CommandLine.arguments.count > 1 ? Double(CommandLine.arguments[1])! : 0.3
let (centers, kw) = layout()
let all = SwipeWordsData.english.split(separator: " ").map(String.init)
let lexicon = SwipeDecoder.Lexicon(words: all)
var rng = Rng(s: 42)
// Words picked as often as they're typed (Zipf), from the 8,000 most common, 2+ different keys.
var tests: [String] = []
while tests.count < 600 {
    let rank = Int(exp(rng.next() * log(8000.0))) - 1
    let w = all[rank]
    if SwipeDecoder.Lexicon.entry(w, rank: 0) != nil { tests.append(w) }
}
var decoder = SwipeDecoder(keyCenters: centers, keyWidth: kw)
let env = ProcessInfo.processInfo.environment
if let v = env["REACH"] { decoder.reach = CGFloat(Double(v)!) }
if let v = env["ENDS"] { decoder.endReach = CGFloat(Double(v)!) }
if let v = env["SHAPE"] { decoder.shapeSpread = Double(v)! }
if let v = env["FREQ"] { decoder.frequencyWeight = Double(v)! }
var top1 = 0, top3 = 0, misses: [String] = []
let start = Date()
for w in tests {
    let guesses = decoder.words(for: swipe(w, centers, kw, spread: spread, rng: &rng), lexicon: lexicon)
    if guesses.first == w { top1 += 1 } else if misses.count < 25 { misses.append("\(w)→\(guesses.joined(separator: "/"))") }
    if guesses.contains(w) { top3 += 1 }
}
let ms = Date().timeIntervalSince(start) * 1000 / Double(tests.count)
print(String(format: "spread %.2f key: first guess %.1f%%, top 3 %.1f%%, %.2f ms a swipe", spread,
             Double(top1) * 100 / Double(tests.count), Double(top3) * 100 / Double(tests.count), ms))
print("misses:", misses.joined(separator: "  "))
