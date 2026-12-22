//
//  SinhalaWijesekara.swift
//  KeyboardUI (shared)
//
//  Sinhala keys in the standard Wijesekara arrangement (SLS 1134 Rev. 3,
//  the Sri Lankan standard; key map checked against the m17n
//  si-wijesekara input method). As on a Sinhala typewriter, a few keys
//  combine with what was just typed, and the kombuva (ෙ) is typed before
//  its consonant:
//
//    ෙ then ක        → කෙ      (ෙ ෙ then ක → කෛ)
//    කෙ then ්        → කේ      කෙ then ා → කො   කො then ් → කෝ   කෙ then ෟ → කෞ
//    අ then ා / ැ / ෑ → ආ / ඇ / ඈ
//    එ then ් → ඒ    ඔ then ් → ඕ    ඔ then ෟ → ඖ    උ then ෟ → ඌ    ඍ then ෘ → ඎ
//    ්‍ය (yansaya) and ්‍ර (rakaransaya) go in front of a kombuva or an i-sign.
//    The sanyaka key turns ද ග ඩ ජ into ඳ ඟ ඬ ඦ.
//
//  Android (KeyBrainAndroid) has the same rules in SinhalaWijesekara.kt.
//

import Foundation

/// What a key does to the text: take `remove` off the end, then add `insert`.
struct SinhalaEdit: Equatable {
    var remove: String = ""
    var insert: String
}

/// Keeps the one thing the text alone can't tell: a kombuva typed but still
/// waiting for its consonant.
struct SinhalaWijesekara {

    /// The keys, row by row, as the standard puts them (Q row, A row, Z row),
    /// with ්‍ර and the sanyaka at the end of the middle row (on a typewriter
    /// they're on keys a phone doesn't have). Shift gives each key's second letter.
    static let rows: [[String]] = [
        ["ු", "අ", "ැ", "ර", "එ", "හ", "ම", "ස", "ද", "ච", "ඤ"],
        ["්", "ි", "ා", "ෙ", "ට", "ය", "ව", "න", "ක", "ත", rakaransaya],
        ["ං", "ජ", "ඩ", "ඉ", "බ", "ප", "ල", "ග"],
    ]
    static let shiftedRows: [[String]] = [
        ["ූ", "උ", "ෑ", "ඍ", "ඔ", "ශ", "ඹ", "ෂ", "ධ", "ඡ", "ඥ"],
        ["ෟ", "ී", "ෘ", "ෆ", "ඨ", yansaya, "ළු", "ණ", "ඛ", "ථ", sanyaka],
        ["ඞ", "ඣ", "ඪ", "ඊ", "භ", "ඵ", "ළ", "ඝ"],
    ]

    static let kombuva = "ෙ"
    static let doubleKombuva = "ෛ"
    static let yansaya = "්\u{200D}ය"
    static let rakaransaya = "්\u{200D}ර"
    /// The sanyaka key's label; it changes the letter before it.
    static let sanyaka = "ඳ"

    /// 0 = none, 1 = ෙ waiting, 2 = ෛ waiting.
    private(set) var waitingKombuva = 0

    mutating func reset() { waitingKombuva = 0 }

    static func isConsonant(_ scalar: Unicode.Scalar) -> Bool {
        (0x0D9A...0x0DC6).contains(scalar.value)
    }

    /// The edit for one key, given the text before the cursor.
    mutating func edit(for key: String, before context: String) -> SinhalaEdit {
        let last = context.unicodeScalars.last.map { String($0) } ?? ""
        let waiting = waitingKombuva
        waitingKombuva = 0

        // Sanyaka: ද ග ඩ ජ just typed become ඳ ඟ ඬ ඦ (also with their
        // kombuva: දෙ → ඳෙ). Otherwise it types ඳ, like any consonant.
        if key == Self.sanyaka {
            let pairs = ["ද": "ඳ", "ග": "ඟ", "ඩ": "ඬ", "ජ": "ඦ"]
            if let joined = pairs[last] { return SinhalaEdit(remove: last, insert: joined) }
            if last == Self.kombuva || last == Self.doubleKombuva,
               let previous = context.unicodeScalars.dropLast().last.map({ String($0) }),
               let joined = pairs[previous] {
                return SinhalaEdit(remove: previous + last, insert: joined + last)
            }
        }

        // A consonant takes the kombuva typed before it.
        if let first = key.unicodeScalars.first, Self.isConsonant(first) {
            if waiting == 1, last == Self.kombuva { return SinhalaEdit(remove: last, insert: key + Self.kombuva) }
            if waiting == 2, last == Self.doubleKombuva { return SinhalaEdit(remove: last, insert: key + Self.doubleKombuva) }
            return SinhalaEdit(insert: key)
        }

        switch key {
        case Self.kombuva:
            if waiting == 1, last == Self.kombuva {
                waitingKombuva = 2
                return SinhalaEdit(remove: last, insert: Self.doubleKombuva)
            }
            waitingKombuva = 1
            return SinhalaEdit(insert: Self.kombuva)

        case "්":
            switch last {
            case "එ": return SinhalaEdit(remove: last, insert: "ඒ")
            case "ඔ": return SinhalaEdit(remove: last, insert: "ඕ")
            case "ෙ": return SinhalaEdit(remove: last, insert: "ේ")
            case "ො": return SinhalaEdit(remove: last, insert: "ෝ")
            default: return SinhalaEdit(insert: key)
            }
        case "ා":
            switch last {
            case "අ": return SinhalaEdit(remove: last, insert: "ආ")
            case "ෙ": return SinhalaEdit(remove: last, insert: "ො")
            default: return SinhalaEdit(insert: key)
            }
        case "ැ":
            return last == "අ" ? SinhalaEdit(remove: last, insert: "ඇ") : SinhalaEdit(insert: key)
        case "ෑ":
            return last == "අ" ? SinhalaEdit(remove: last, insert: "ඈ") : SinhalaEdit(insert: key)
        case "ෟ":
            switch last {
            case "උ": return SinhalaEdit(remove: last, insert: "ඌ")
            case "ඔ": return SinhalaEdit(remove: last, insert: "ඖ")
            case "ෙ": return SinhalaEdit(remove: last, insert: "ෞ")
            default: return SinhalaEdit(insert: key)
            }
        case "ෘ":
            return last == "ඍ" ? SinhalaEdit(remove: last, insert: "ඎ") : SinhalaEdit(insert: key)
        case Self.yansaya:
            // Goes between the consonant and its kombuva: කෙ → ක්‍යෙ
            if last == "ෙ" || last == "ෛ" { return SinhalaEdit(remove: last, insert: key + last) }
            return SinhalaEdit(insert: key)
        case Self.rakaransaya:
            if ["ි", "ී", "ෙ", "ෛ"].contains(last) { return SinhalaEdit(remove: last, insert: key + last) }
            return SinhalaEdit(insert: key)
        default:
            return SinhalaEdit(insert: key)
        }
    }
}
