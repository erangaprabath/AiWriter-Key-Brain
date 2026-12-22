//
//  SinhalaPhonetic.swift
//  KeyboardUI (shared)
//
//  Phonetic Sinhala: the user types Singlish on the English keys and the
//  word turns into Sinhala letters as they type ("mama gedara" → "මම ගෙදර").
//  The keyboard keeps the Latin letters of the word being typed and renders
//  them again on every key, so a later letter can change an earlier one
//  ("k" → "ක්", "ka" → "ක", "kaa" → "කා").
//
//  Scheme (the common Singlish one):
//    vowels      a අ  aa ආ  A/ae ඇ  AA/Aa ඈ  i ඉ  ii/I ඊ  u උ  uu/U ඌ
//                e එ  ee/E ඒ  o ඔ  oo/O ඕ  ai ඓ  au ඖ
//                after a consonant they become signs: ka ක  kaa කා  ki කි  ke කෙ …
//    consonants  k ක  K/kh ඛ  g ග  G/gh ඝ  c/ch ච  Ch/chh ඡ  j ජ  J/jh ඣ  ny ඤ  gn ඥ
//                t ට  T ඨ  th ත  Th ථ  q ද  Q/qh ධ  d ඩ  D/dh ඪ  n න  N ණ
//                p ප  P/ph ඵ  f ෆ  b බ  B/bh භ  m ම  y ය  r ර  l ල  L ළ
//                w/v ව  s ස  sh ශ  S/Sh ෂ  h හ
//    sanyaka     zg ඟ  zq ඳ  zd ඬ  zj ඦ  zb ඹ
//    ං           x, or n before g or h (nangi → නංගි, sinhala → සිංහල)
//    ්           a consonant with no vowel after it (mam → මම්)
//    ්‍ය ්‍ර        y or r straight after a consonant (sathya → සත්‍ය, kramaya → ක්‍රමය)
//
//  Android (KeyBrainAndroid) has the same rules in SinhalaPhonetic.kt: keep
//  them in step.
//

import Foundation

enum SinhalaPhonetic {

    /// Independent vowel and the sign it becomes after a consonant ("" = the
    /// consonant's own "a"). Longest first, so "aa" wins over "a".
    private static let vowels: [(latin: String, letter: String, sign: String)] = [
        ("aa", "ආ", "ා"), ("Aa", "ඈ", "ෑ"), ("AA", "ඈ", "ෑ"), ("ae", "ඇ", "ැ"),
        ("ai", "ඓ", "ෛ"), ("au", "ඖ", "ෞ"),
        ("ii", "ඊ", "ී"), ("uu", "ඌ", "ූ"), ("ee", "ඒ", "ේ"), ("oo", "ඕ", "ෝ"),
        ("a", "අ", ""), ("A", "ඇ", "ැ"),
        ("i", "ඉ", "ි"), ("I", "ඊ", "ී"),
        ("u", "උ", "ු"), ("U", "ඌ", "ූ"),
        ("e", "එ", "ෙ"), ("E", "ඒ", "ේ"),
        ("o", "ඔ", "ො"), ("O", "ඕ", "ෝ"),
    ]

    /// Longest first ("chh" before "ch" before "c").
    private static let consonants: [(latin: String, letter: String)] = [
        ("chh", "ඡ"),
        ("ch", "ච"), ("Ch", "ඡ"), ("kh", "ඛ"), ("gh", "ඝ"), ("jh", "ඣ"), ("ny", "ඤ"), ("gn", "ඥ"),
        ("th", "ත"), ("Th", "ථ"), ("qh", "ධ"), ("dh", "ඪ"), ("Dh", "ඪ"), ("ph", "ඵ"), ("bh", "භ"),
        ("sh", "ශ"), ("Sh", "ෂ"),
        ("zg", "ඟ"), ("zq", "ඳ"), ("zd", "ඬ"), ("zD", "ඬ"), ("zj", "ඦ"), ("zb", "ඹ"),
        ("k", "ක"), ("K", "ඛ"), ("q", "ද"), ("Q", "ධ"), ("g", "ග"), ("G", "ඝ"), ("c", "ච"), ("C", "ච"),
        ("j", "ජ"), ("X", "ඞ"), ("J", "ඣ"),
        ("t", "ට"), ("T", "ඨ"), ("d", "ඩ"), ("D", "ඪ"), ("n", "න"), ("N", "ණ"),
        ("p", "ප"), ("P", "ඵ"), ("f", "ෆ"), ("F", "ෆ"), ("b", "බ"), ("B", "භ"),
        ("m", "ම"), ("M", "ම"), ("y", "ය"), ("Y", "ය"), ("r", "ර"), ("R", "ර"),
        ("l", "ල"), ("L", "ළ"), ("w", "ව"), ("W", "ව"), ("v", "ව"), ("V", "ව"),
        ("s", "ස"), ("S", "ෂ"), ("h", "හ"), ("H", "හ"),
    ]

    private static let virama = "්"
    private static let zwj = "\u{200D}"
    private static let anusvara = "ං"

    /// Whether this key is part of a phonetic word (letters; everything else
    /// ends the word).
    static func isWordKey(_ key: String) -> Bool {
        key.count == 1 && key.unicodeScalars.allSatisfy { ("a"..."z").contains($0) || ("A"..."Z").contains($0) }
    }

    /// The Sinhala for one word typed in Latin letters.
    static func render(_ latin: String) -> String {
        let chars = Array(latin)
        var output = ""
        /// A consonant still waiting for its vowel (or ් if none comes).
        var pending: String?
        var index = 0

        func matches(_ token: String, at i: Int) -> Bool {
            let t = Array(token)
            guard i + t.count <= chars.count else { return false }
            return Array(chars[i..<(i + t.count)]) == t
        }
        func vowel(at i: Int) -> (latin: String, letter: String, sign: String)? {
            vowels.first { matches($0.latin, at: i) }
        }
        func addConsonant(_ letter: String) {
            if let previous = pending {
                // y and r straight after a consonant join it (yansaya, rakaransaya).
                if (letter == "ය" || letter == "ර") && previous != "ර" && !previous.hasSuffix(zwj + "ය")
                    && !previous.hasSuffix(zwj + "ර") {
                    pending = previous + virama + zwj + letter
                    return
                }
                output += previous + virama
            }
            pending = letter
        }
        func flush() {
            if let consonant = pending { output += consonant + virama }
            pending = nil
        }

        while index < chars.count {
            // A vowel: a sign on the waiting consonant, or a letter of its own.
            if let v = vowel(at: index) {
                if let consonant = pending {
                    output += consonant + v.sign
                    pending = nil
                } else {
                    output += v.letter
                }
                index += v.latin.count
                continue
            }
            // ං: "x", or n before g or h (ං is far more common there than න්).
            if chars[index] == "x" || (chars[index] == "n" && index + 1 < chars.count
                                       && (chars[index + 1] == "g" || chars[index + 1] == "h")) {
                if let consonant = pending { output += consonant }   // kax → කං
                pending = nil
                output += anusvara
                index += 1
                continue
            }
            if let c = consonants.first(where: { matches($0.latin, at: index) }) {
                addConsonant(c.letter)
                index += c.latin.count
                continue
            }
            // Anything else stays as typed.
            flush()
            output.append(chars[index])
            index += 1
        }
        flush()
        return output
    }
}
