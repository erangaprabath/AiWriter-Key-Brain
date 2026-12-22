//
//  TamilPhonetic.swift
//  KeyboardUI — Support
//
//  Phonetic Tamil: the word is typed in English letters and shown in Tamil,
//  redrawn on every letter (ammaa → அம்மா, vaNakkam → வணக்கம், thamizh → தமிழ்).
//  A short a at the end stays short, as Tamil spells it: enna என்ன.
//
//  Vowels (letter / sign after a consonant):
//    a அ   aa A ஆ ா   i இ ி   ii ee I ஈ ீ   u உ ு   uu oo U ஊ ூ
//    e எ ெ   E Ee ஏ ே   ai ஐ ை   o ஒ ொ   O Oo ஓ ோ   au ஔ ௌ
//  Consonants:
//    k g க   ng ங்க (ங் at the end)   s c ch ச   nj ஞ்ச (ஞ் at the end)
//    t d T ட   N ண   th dh த   n ந at the start of a word, ன after
//    p b ப   m ம   y ய   r ர   R ற   l ல   L ள   z zh ழ   v w வ
//    Grantha: j ஜ   sh ஷ   S ஸ   h ஹ   f ஃப   x க்ஸ   ksh க்ஷ
//  Clusters as Tamil spells them: nd ண்ட, nth ndh ந்த, ndr ன்ற, tr rr ற்ற.
//  q ஃ (aaytham). A consonant before another consonant, or at the end of the
//  word, gets the pulli ் (kk க்க, mp ம்ப, naan நான்).
//

import Foundation

enum TamilPhonetic {

    private static let vowels: [(latin: String, letter: String, sign: String)] = [
        ("aa", "ஆ", "ா"), ("Aa", "ஆ", "ா"), ("Ee", "ஏ", "ே"), ("Oo", "ஓ", "ோ"),
        ("ai", "ஐ", "ை"), ("au", "ஔ", "ௌ"),
        ("ii", "ஈ", "ீ"), ("ee", "ஈ", "ீ"), ("uu", "ஊ", "ூ"), ("oo", "ஊ", "ூ"),
        ("a", "அ", ""), ("A", "ஆ", "ா"),
        ("i", "இ", "ி"), ("I", "ஈ", "ீ"),
        ("u", "உ", "ு"), ("U", "ஊ", "ூ"),
        ("e", "எ", "ெ"), ("E", "ஏ", "ே"),
        ("o", "ஒ", "ொ"), ("O", "ஓ", "ோ"),
    ]

    /// `letter` takes the vowel; `alone` is used when no vowel follows
    /// (before another consonant, or at the end): ng is ங்க before a vowel
    /// (engaL எங்கள்) but ங் on its own.
    private static let consonants: [(latin: String, letter: String, alone: String)] = [
        ("ksh", "க்ஷ", "க்ஷ"), ("ndr", "ன்ற", "ன்ற"), ("nth", "ந்த", "ந்த"), ("ndh", "ந்த", "ந்த"),
        ("ng", "ங்க", "ங"), ("nj", "ஞ்ச", "ஞ"), ("nd", "ண்ட", "ண்ட"),
        ("tr", "ற்ற", "ற்ற"), ("rr", "ற்ற", "ற்ற"),
        ("th", "த", "த"), ("dh", "த", "த"), ("ch", "ச", "ச"), ("sh", "ஷ", "ஷ"), ("zh", "ழ", "ழ"),
        ("k", "க", "க"), ("K", "க", "க"), ("g", "க", "க"), ("G", "க", "க"),
        ("s", "ச", "ச"), ("c", "ச", "ச"), ("C", "ச", "ச"), ("S", "ஸ", "ஸ"),
        ("t", "ட", "ட"), ("T", "ட", "ட"), ("d", "ட", "ட"), ("D", "ட", "ட"),
        ("N", "ண", "ண"),
        ("p", "ப", "ப"), ("P", "ப", "ப"), ("b", "ப", "ப"), ("B", "ப", "ப"),
        ("m", "ம", "ம"), ("M", "ம", "ம"), ("y", "ய", "ய"), ("Y", "ய", "ய"),
        ("r", "ர", "ர"), ("R", "ற", "ற"), ("l", "ல", "ல"), ("L", "ள", "ள"),
        ("z", "ழ", "ழ"), ("Z", "ழ", "ழ"), ("v", "வ", "வ"), ("V", "வ", "வ"), ("w", "வ", "வ"), ("W", "வ", "வ"),
        ("j", "ஜ", "ஜ"), ("J", "ஜ", "ஜ"), ("h", "ஹ", "ஹ"), ("H", "ஹ", "ஹ"),
        ("f", "ஃப", "ஃப"), ("F", "ஃப", "ஃப"), ("x", "க்ஸ", "க்ஸ"), ("X", "க்ஸ", "க்ஸ"),
    ]

    private static let pulli = "்"
    private static let aaytham = "ஃ"

    /// A letter key that's part of a word (a–z, A–Z).
    static func isWordKey(_ key: String) -> Bool {
        SinhalaPhonetic.isWordKey(key)
    }

    static func render(_ latin: String) -> String {
        let chars = Array(latin)
        var output = ""
        var pending: (letter: String, alone: String)?
        var index = 0

        func matches(_ token: String, at i: Int) -> Bool {
            let t = Array(token)
            guard i + t.count <= chars.count else { return false }
            return Array(chars[i..<(i + t.count)]) == t
        }
        func flush() {
            if let consonant = pending { output += consonant.alone + pulli }
            pending = nil
        }

        while index < chars.count {
            if let v = vowels.first(where: { matches($0.latin, at: index) }) {
                if let consonant = pending {
                    output += consonant.letter + v.sign
                    pending = nil
                } else {
                    output += v.letter
                }
                index += v.latin.count
                continue
            }
            if chars[index] == "q" || chars[index] == "Q" {
                flush()
                output += aaytham
                index += 1
                continue
            }
            // n: ந to start a word, ன inside it.
            if chars[index] == "n", !(consonants.contains { $0.latin.count > 1 && $0.latin.hasPrefix("n") && matches($0.latin, at: index) }) {
                flush()
                let letter = output.isEmpty ? "ந" : "ன"
                pending = (letter, letter)
                index += 1
                continue
            }
            if let c = consonants.first(where: { matches($0.latin, at: index) }) {
                flush()
                pending = (c.letter, c.alone)
                index += c.latin.count
                continue
            }
            flush()
            output.append(chars[index])
            index += 1
        }
        flush()
        return output
    }
}
