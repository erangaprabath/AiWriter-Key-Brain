//
//  DevanagariPhonetic.swift
//  KeyboardUI — Support
//
//  Phonetic Hindi, Marathi and Nepali: the word is typed in English letters,
//  the way people write them in chats, and shown in Devanagari, redrawn on
//  every letter (namaste → नमस्ते, namaskar → नमस्कार, kasto → कस्तो).
//
//  Vowels (letter / sign after a consonant):
//    a अ   aa A आ ा   i इ ि   ii ee I ई ी   u उ ु   uu oo U ऊ ू
//    e ei ए े   ai ऐ ै   o ओ ो   au औ ौ   RRi ऋ ृ
//  Consonants:
//    k क  kh ख  g ग  gh घ  c ch च  chh Ch छ  j ज  jh झ
//    T ट  Th ठ  D ड  Dh ढ  N ण   t त  th थ  d द  dh ध  n न
//    p प  ph फ  b ब  bh भ  m म   y य  r र  l ल  v w व
//    s स  sh श  S Sh ष  h ह   x ksh क्ष  cch च्छ   (Marathi: L ळ, z झ)
//    With a dot (Urdu sounds): q क़  K ख़  G ग़  z ज़  f फ़  R ड़  Rh ढ़
//    M ं (anusvara)
//
//  Each language as its speakers type it:
//  - A final i is long: bhi भी, mi मी, timi तिमी. A final a is long in
//    Hindi and Marathi (kya क्या, mala मला) but stays short in Nepali, where
//    long is typed aa (chha छ, aama आमा).
//    A consonant at the end stays bare: kal कल, ghar घर.
//  - n before another consonant, and m before p b: ं in Hindi and Marathi
//    (hindi हिंदी, sundar सुंदर, aamba आंबा), joined in Nepali (hunchha
//    हुन्छ). Hindi also writes ं at the end after e, ai, ei, o: hain हैं,
//    mein में, logon लोगों.
//  - Two consonants join (क्य, स्त, र्म) when the language writes them
//    joined: the same letter twice (pakka पक्का), at the end of a word
//    (dost दोस्त), before y r v (pyaar प्यार), after s sh (namaste नमस्ते),
//    r before another (dharm धर्म), n m l r before h (tumhi तुम्ही).
//    Hindi and Marathi verb endings keep the vowel (karna करना, karto करतो,
//    kartoy करतोय), and so does any other pair (matlab मतलब). Nepali joins
//    every pair (garchha गर्छ, sakchha सक्छ).
//  - Each language has a short list of everyday words whose spelling the
//    rules can't guess (bhai भाई, nahi नाही in Marathi, cha छ in Nepali).
//

import Foundation

enum DevanagariPhonetic {

    private struct Vowel: Equatable {
        let latin: String
        let letter: String
        let sign: String
    }

    private struct Consonant: Equatable {
        let latin: String
        let letter: String
    }

    private enum Token: Equatable {
        case vowel(Vowel)
        case consonant(Consonant)
        case anusvara
        case other(Character)
    }

    /// How a language is typed and written.
    private struct Rules {
        /// A final a after a consonant is ा (kya क्या), not the consonant's own (chha छ).
        let longFinalA: Bool
        /// n before a stop or s/sh is ं (हिंदी), not न् (हुन्छ).
        let nasalBeforeConsonant: Bool
        /// n at the end after e, ai, ei, o is ं (हैं).
        let nasalAtEnd: Bool
        /// The second letters of verb endings that keep their vowel (करना, करतो).
        let endings: Set<String>
        /// Letters a verb ending may end with (Marathi करतोय, करतोस).
        let endingTails: Set<String>
        /// Two consonants no other rule covers join (Nepali) or keep the vowel.
        let joinsOtherPairs: Bool
        /// Letters only this language has, or types its own way (Marathi L ळ, z झ).
        let extraConsonants: [Consonant]
        let words: [String: String]
    }

    /// Longest first, so "aa" wins over "a".
    private static let vowels: [Vowel] = [
        ("RRi", "ऋ", "ृ"),
        ("aa", "आ", "ा"), ("ai", "ऐ", "ै"), ("au", "औ", "ौ"), ("ei", "ए", "े"),
        ("ee", "ई", "ी"), ("ii", "ई", "ी"), ("oo", "ऊ", "ू"), ("uu", "ऊ", "ू"),
        ("A", "आ", "ा"), ("I", "ई", "ी"), ("U", "ऊ", "ू"),
        ("a", "अ", ""), ("i", "इ", "ि"), ("u", "उ", "ु"), ("e", "ए", "े"), ("o", "ओ", "ो"),
    ].map { Vowel(latin: $0.0, letter: $0.1, sign: $0.2) }

    private static let baseConsonants: [Consonant] = [
        ("ksh", "क्ष"), ("cch", "च्छ"), ("chh", "छ"),
        ("kh", "ख"), ("gh", "घ"), ("ch", "च"), ("Ch", "छ"), ("jh", "झ"),
        ("Th", "ठ"), ("Dh", "ढ"), ("Rh", "ढ़"), ("th", "थ"), ("dh", "ध"),
        ("ph", "फ"), ("bh", "भ"), ("sh", "श"), ("Sh", "ष"),
        ("k", "क"), ("K", "ख़"), ("g", "ग"), ("G", "ग़"), ("c", "च"), ("j", "ज"), ("z", "ज़"),
        ("T", "ट"), ("D", "ड"), ("R", "ड़"), ("N", "ण"),
        ("t", "त"), ("d", "द"), ("n", "न"),
        ("p", "प"), ("f", "फ़"), ("b", "ब"), ("m", "म"),
        ("y", "य"), ("r", "र"), ("l", "ल"), ("v", "व"), ("w", "व"),
        ("s", "स"), ("S", "ष"), ("h", "ह"), ("q", "क़"), ("x", "क्ष"),
    ].map { Consonant(latin: $0.0, letter: $0.1) }

    private static let virama = "्"
    private static let anusvara = "ं"

    /// Each letter and its aspirated pair, which also join (patthar पत्थर, buddhi बुद्धि).
    private static let aspirated: [String: String] = [
        "क": "ख", "ग": "घ", "च": "छ", "ज": "झ", "ट": "ठ", "ड": "ढ", "त": "थ", "द": "ध", "प": "फ", "ब": "भ",
    ]
    /// Letters that n before them turns into ं (the stops and s, sh).
    private static let takesAnusvara: Set<Unicode.Scalar> = Set("कखगघचछजझटठडढतथदधपफबभसशष".unicodeScalars)
    /// Letters that m before them turns into ं (लंबा, आंबा).
    private static let takesAnusvaraAfterM: Set<Unicode.Scalar> = Set("पफबभ".unicodeScalars)

    // MARK: - Each language

    private static let hindi = Rules(
        longFinalA: true, nasalBeforeConsonant: true, nasalAtEnd: true,
        endings: ["न", "त", "क"], endingTails: [], joinsOtherPairs: false, extraConsonants: [],
        words: [
            "bhai": "भाई", "bhaiya": "भैया", "gai": "गई", "nai": "नई", "kai": "कई",
            "main": "मैं", "mein": "में", "maine": "मैंने", "hoon": "हूं", "hun": "हूं", "tu": "तू",
            "nahi": "नहीं", "nahin": "नहीं", "nhi": "नहीं", "kahin": "कहीं", "yahin": "यहीं", "wahin": "वहीं",
            "kyun": "क्यों", "kyon": "क्यों", "kyunki": "क्योंकि", "kyonki": "क्योंकि",
            "yeh": "यह", "woh": "वह", "haan": "हां",
            "kahan": "कहां", "kahaan": "कहां", "yahan": "यहां", "yahaan": "यहां",
            "wahan": "वहां", "wahaan": "वहां", "jahan": "जहां", "jahaan": "जहां",
            "tumhe": "तुम्हें", "tumhein": "तुम्हें", "unhe": "उन्हें", "unhein": "उन्हें", "inhe": "इन्हें",
            "hume": "हमें", "humein": "हमें", "hamein": "हमें",
            "acha": "अच्छा", "achha": "अच्छा", "theek": "ठीक", "thik": "ठीक",
            "ladka": "लड़का", "ladki": "लड़की", "ladke": "लड़के",
            "thoda": "थोड़ा", "thodi": "थोड़ी", "thode": "थोड़े", "bada": "बड़ा", "badi": "बड़ी", "bade": "बड़े",
            "padh": "पढ़", "padhna": "पढ़ना", "padhai": "पढ़ाई",
            "chhota": "छोटा", "chota": "छोटा", "chhoti": "छोटी", "choti": "छोटी",
            "jaldi": "जल्दी", "kripya": "कृपया", "kripaya": "कृपया", "gyan": "ज्ञान", "gyaan": "ज्ञान",
            "chahiye": "चाहिए", "chaahiye": "चाहिए", "pyar": "प्यार", "zyada": "ज़्यादा", "jyada": "ज़्यादा",
            "pani": "पानी", "khana": "खाना", "jana": "जाना", "shadi": "शादी", "kamra": "कमरा",
            "rehna": "रहना", "kehna": "कहना", "pehle": "पहले", "behen": "बहन",
            "bohot": "बहुत", "bohat": "बहुत", "fir": "फिर", "kuch": "कुछ",
            "dhanyawad": "धन्यवाद", "dhanyavad": "धन्यवाद", "namaskar": "नमस्कार",
        ])

    private static let marathi = Rules(
        longFinalA: true, nasalBeforeConsonant: true, nasalAtEnd: false,
        endings: ["न", "त", "क", "ल"], endingTails: ["य", "स", "त"], joinsOtherPairs: false,
        extraConsonants: [Consonant(latin: "L", letter: "ळ"), Consonant(latin: "z", letter: "झ")],
        words: [
            "nahi": "नाही", "kay": "काय", "tu": "तू", "amhi": "आम्ही", "ata": "आता", "kal": "काल",
            "majha": "माझा", "majhi": "माझी", "majhe": "माझे", "maza": "माझा", "mazi": "माझी", "maze": "माझे",
            "kuthe": "कुठे", "khup": "खूप", "chan": "छान", "baba": "बाबा", "dada": "दादा", "tai": "ताई",
            "pani": "पाणी", "jevan": "जेवण", "kon": "कोण", "mhanun": "म्हणून",
            "shala": "शाळा", "vel": "वेळ", "javal": "जवळ", "sakal": "सकाळ", "sakali": "सकाळी",
            "basla": "बसला", "bolla": "बोलला", "mitra": "मित्र", "maitrin": "मैत्रीण",
            "dhanyavad": "धन्यवाद", "dhanyawad": "धन्यवाद", "namaskar": "नमस्कार",
            "ganpati": "गणपती", "ganesh": "गणेश", "zala": "झाला", "zali": "झाली", "zale": "झाले",
        ])

    private static let nepali = Rules(
        longFinalA: false, nasalBeforeConsonant: false, nasalAtEnd: false,
        endings: [], endingTails: [], joinsOtherPairs: true, extraConsonants: [],
        words: [
            // छ typed with ch, as most people do.
            "cha": "छ", "chan": "छन्", "chhan": "छन्", "chu": "छु", "chau": "छौ", "chaina": "छैन", "chhaina": "छैन",
            "huncha": "हुन्छ", "garcha": "गर्छ", "garchu": "गर्छु", "garchan": "गर्छन्", "parcha": "पर्छ",
            "sakcha": "सक्छ", "jancha": "जान्छ", "janchu": "जान्छु", "aauchu": "आउँछु", "aaunchu": "आउँछु",
            "hami": "हामी", "hamro": "हाम्रो", "ramro": "राम्रो", "ramri": "राम्री", "sathi": "साथी",
            "tapai": "तपाईं", "tapaai": "तपाईं", "tapailai": "तपाईंलाई", "malai": "मलाई", "timilai": "तिमीलाई",
            "lai": "लाई", "hoina": "होइन", "kaha": "कहाँ", "kahaa": "कहाँ",
            "khana": "खाना", "khanu": "खानु", "maya": "माया", "kura": "कुरा", "aama": "आमा", "buwa": "बुवा",
            "dai": "दाइ", "bhai": "भाइ", "keti": "केटी", "keta": "केटा", "nepal": "नेपाल", "nepali": "नेपाली",
            "hola": "होला", "bela": "बेला", "garda": "गर्दा", "dhanyabad": "धन्यवाद", "dhanyabaad": "धन्यवाद",
            "pani": "पनि", "kati": "कति", "ani": "अनि", "bholi": "भोलि", "pheri": "फेरि", "ali": "अलि",
            "jati": "जति", "yati": "यति", "dhilo": "ढिलो", "thik": "ठीक", "theek": "ठीक",
            "khaana": "खाना", "manchhe": "मान्छे", "manche": "मान्छे", "namaskar": "नमस्कार",
        ])

    private static func rules(_ language: DevanagariLanguage) -> Rules {
        switch language {
        case .hindi: return hindi
        case .marathi: return marathi
        case .nepali: return nepali
        }
    }

    /// The consonants for a language, longest first.
    private static let consonantsByLanguage: [DevanagariLanguage: [Consonant]] = Dictionary(
        uniqueKeysWithValues: DevanagariLanguage.allCases.map { language in
            let extra = rules(language).extraConsonants
            let shared = baseConsonants.filter { base in !extra.contains { $0.latin == base.latin } }
            return (language, (extra + shared).sorted { $0.latin.count > $1.latin.count })
        })

    /// A letter key that's part of a word (a–z, A–Z).
    static func isWordKey(_ key: String) -> Bool {
        SinhalaPhonetic.isWordKey(key)
    }

    static func render(_ latin: String, language: DevanagariLanguage) -> String {
        let rules = rules(language)
        if let word = rules.words[latin] { return word }
        let tokens = tokenize(latin, consonants: consonantsByLanguage[language] ?? baseConsonants)
        var output = ""
        var index = 0
        while index < tokens.count {
            switch tokens[index] {
            case .consonant(let c):
                if isNasal(tokens, at: index, rules) {
                    output += anusvara
                    index += 1
                    continue
                }
                output += c.letter
                if index + 1 < tokens.count, case .vowel(let v) = tokens[index + 1] {
                    let isLast = index + 2 == tokens.count
                    // Typed short, written long at the end: kya क्या, bhi भी.
                    if isLast, v.latin == "a", rules.longFinalA { output += "ा" }
                    else if isLast, v.latin == "i" { output += "ी" }
                    else { output += v.sign }
                    index += 2
                    continue
                }
                if joins(tokens, at: index, rules) { output += virama }
                index += 1
            case .vowel(let v):
                // A final i after another vowel is long: koi कोई, aai आई.
                if v.latin == "i", index + 1 == tokens.count, index > 0, case .vowel = tokens[index - 1] {
                    output += "ई"
                } else {
                    output += v.letter
                }
                index += 1
            case .anusvara:
                output += anusvara
                index += 1
            case .other(let character):
                output.append(character)
                index += 1
            }
        }
        return output
    }

    // MARK: - Reading the Latin letters

    private static func tokenize(_ latin: String, consonants: [Consonant]) -> [Token] {
        let chars = Array(latin)
        var tokens: [Token] = []
        var index = 0

        func matches(_ token: String, at i: Int) -> Bool {
            let t = Array(token)
            guard i + t.count <= chars.count else { return false }
            return Array(chars[i..<(i + t.count)]) == t
        }

        while index < chars.count {
            if let v = vowels.first(where: { matches($0.latin, at: index) }) {
                tokens.append(.vowel(v))
                index += v.latin.count
            } else if let c = consonants.first(where: { matches($0.latin, at: index) }) {
                tokens.append(.consonant(c))
                index += c.latin.count
            } else if chars[index] == "M" {
                tokens.append(.anusvara)
                index += 1
            } else if chars[index].isUppercase, let lower = chars[index].lowercased().first,
                      let token = single(lower, consonants: consonants) {
                // A capital with no letter of its own is the small one (B is b).
                tokens.append(token)
                index += 1
            } else {
                tokens.append(.other(chars[index]))
                index += 1
            }
        }
        return tokens
    }

    private static func single(_ character: Character, consonants: [Consonant]) -> Token? {
        let latin = String(character)
        if let v = vowels.first(where: { $0.latin == latin }) { return .vowel(v) }
        if let c = consonants.first(where: { $0.latin == latin }) { return .consonant(c) }
        return nil
    }

    // MARK: - Rules

    private static func consonant(_ tokens: [Token], at index: Int) -> Consonant? {
        guard index < tokens.count, case .consonant(let c) = tokens[index] else { return nil }
        return c
    }

    private static func isVowel(_ tokens: [Token], at index: Int) -> Bool {
        guard index >= 0, index < tokens.count, case .vowel = tokens[index] else { return false }
        return true
    }

    /// A verb ending follows: the consonant at `index` is one of the
    /// language's endings and only one vowel comes after it (karna, karto),
    /// or a vowel and one of its tails (Marathi kartoy, kartos).
    private static func isEnding(_ tokens: [Token], at index: Int, _ rules: Rules) -> Bool {
        guard let c = consonant(tokens, at: index), rules.endings.contains(c.letter),
              isVowel(tokens, at: index + 1) else { return false }
        if index + 2 == tokens.count { return true }
        guard index + 3 == tokens.count, let tail = consonant(tokens, at: index + 2) else { return false }
        return rules.endingTails.contains(tail.letter)
    }

    /// This n or m is written ं: n before a stop or s/sh (hindi हिंदी), m
    /// before p b (lamba लंबा), n at the end after e, ai, ei, o (hain हैं),
    /// as the language does. Not before a verb ending: jaanta जानता.
    private static func isNasal(_ tokens: [Token], at index: Int, _ rules: Rules) -> Bool {
        guard let c = consonant(tokens, at: index), c.latin == "n" || c.latin == "m",
              index > 0, case .vowel(let before) = tokens[index - 1] else { return false }
        if c.latin == "m" {
            guard rules.nasalBeforeConsonant, let next = consonant(tokens, at: index + 1),
                  let first = next.letter.unicodeScalars.first else { return false }
            return takesAnusvaraAfterM.contains(first)
        }
        if index + 1 == tokens.count {
            return rules.nasalAtEnd && ["e", "ei", "ai", "o"].contains(before.latin)
        }
        guard rules.nasalBeforeConsonant, let next = consonant(tokens, at: index + 1),
              let first = next.letter.unicodeScalars.first, takesAnusvara.contains(first) else { return false }
        return !isEnding(tokens, at: index + 1, rules)
    }

    /// The consonant at `index` joins the next one with ् (क्य, स्त), or keeps
    /// its vowel (कर in करना).
    private static func joins(_ tokens: [Token], at index: Int, _ rules: Rules) -> Bool {
        guard let first = consonant(tokens, at: index),
              let second = consonant(tokens, at: index + 1),
              !isNasal(tokens, at: index + 1, rules) else { return false }
        let a = first.letter, b = second.letter
        if a == b || aspirated[a] == b { return true }          // pakka पक्का, patthar पत्थर
        if index + 2 == tokens.count { return true }             // dost दोस्त, dharm धर्म
        if ["य", "र", "व"].contains(b) { return true }           // kya क्या, prem प्रेम, swaagat स्वागत
        if ["स", "श", "ष"].contains(a) { return true }           // namaste नमस्ते, dushman दुश्मन
        if b == "ह", ["न", "म", "ल", "र", "ळ"].contains(a) { return true }   // tumhi तुम्ही
        if isEnding(tokens, at: index + 1, rules) { return false }   // karna करना, karto करतो
        if a == "र" { return true }                              // garmi गर्मी
        return rules.joinsOtherPairs                             // garchha गर्छ; matlab मतलब
    }
}
