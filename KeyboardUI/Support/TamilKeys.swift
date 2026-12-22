//
//  TamilKeys.swift
//  KeyboardUI — Support
//
//  Tamil letters on the keys, in the standard Tamil99 layout. As in Tamil99:
//  - a vowel typed after a consonant becomes its sign (க + ஆ → கா);
//  - the pulli ் is added for you between a consonant and the same one
//    (க + க → க்க) and in the usual pairs ங்க ஞ்ச ண்ட ந்த ம்ப ன்ற;
//  - the ் key adds it anywhere else.
//  Shift gives the Grantha letters (ஸ ஷ ஜ ஹ க்ஷ ஸ்ரீ) and ஃ.
//  (ஞ is on the bottom row: Tamil99 puts it where a phone has no key.)
//

import Foundation

enum TamilKeys {

    static let rows: [[String]] = [
        ["ஆ", "ஈ", "ஊ", "ஐ", "ஏ", "ள", "ற", "ன", "ட", "ண", "ச"],
        ["அ", "இ", "உ", "்", "எ", "க", "ப", "ம", "த", "ந", "ய"],
        ["ஔ", "ஓ", "ஒ", "வ", "ங", "ல", "ர", "ழ", "ஞ"],
    ]
    static let shiftedRows: [[String]] = [
        ["ஸ", "ஷ", "ஜ", "ஹ", "க்ஷ", "ஸ்ரீ", "ஃ", "ௐ", "₹"],
        rows[1],
        rows[2],
    ]

    private static let signs: [String: String] = [
        "ஆ": "ா", "இ": "ி", "ஈ": "ீ", "உ": "ு", "ஊ": "ூ",
        "எ": "ெ", "ஏ": "ே", "ஐ": "ை", "ஒ": "ொ", "ஓ": "ோ", "ஔ": "ௌ",
    ]
    /// The second letters that join the first with a pulli.
    private static let pairs: [String: String] = [
        "ங": "க", "ஞ": "ச", "ண": "ட", "ந": "த", "ம": "ப", "ன": "ற",
    ]

    static func isConsonant(_ scalar: Unicode.Scalar) -> Bool {
        (0x0B95...0x0BB9).contains(scalar.value)
    }

    /// What one key types, given the text before the cursor.
    static func edit(for key: String, before context: String) -> SinhalaEdit {
        guard let lastScalar = context.unicodeScalars.last, isConsonant(lastScalar) else {
            return SinhalaEdit(insert: key)
        }
        let last = String(lastScalar)
        if let sign = signs[key] { return SinhalaEdit(insert: sign) }
        if key == last || pairs[last] == key { return SinhalaEdit(insert: "்" + key) }
        return SinhalaEdit(insert: key)
    }
}
