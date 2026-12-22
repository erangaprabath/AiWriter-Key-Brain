//
//  SensitiveDataMasker.swift
//  Core (shared by the app and the keyboard)
//
//  Card and bank details never go to the AI. Before any text is sent, card
//  numbers, IBANs, account numbers, CVVs, one-time codes, PINs, passwords and
//  API keys are swapped for placeholders like "[CARD_1]"; when the result comes
//  back, the real values are put back on the iPhone. Works for every country:
//  cards by the Luhn check, IBANs by the ISO 13616 mod-97 check, and local
//  account formats (sort code, BSB, IFSC, routing, CLABE…) when a label such
//  as "account" or "sort code" is next to them.
//
//  A false alarm costs nothing (the value is restored), so it errs on the side
//  of masking. It can't catch everything: a password with no label looks like
//  any other word.
//

import Foundation

nonisolated struct MaskedText: Sendable {
    /// The text with placeholders, safe to send.
    let text: String
    /// Placeholder → original value.
    let values: [String: String]

    var isMasked: Bool { !values.isEmpty }

    /// Puts the original values back into an AI result. A placeholder the AI
    /// dropped simply stays out (nothing leaks either way).
    func restore(_ result: String) -> String {
        guard isMasked else { return result }
        let pattern = #"\[\s*([A-Za-z]+)[ _\-]?(\d+)\s*\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return result }
        let ns = result as NSString
        var output = result
        for match in regex.matches(in: result, range: NSRange(location: 0, length: ns.length)).reversed() {
            let kind = ns.substring(with: match.range(at: 1)).uppercased()
            let number = ns.substring(with: match.range(at: 2))
            guard let value = values["[\(kind)_\(number)]"],
                  let range = Range(match.range, in: output) else { continue }
            output.replaceSubrange(range, with: value)
        }
        return output
    }
}

nonisolated enum SensitiveDataMasker {

    enum Kind: String, CaseIterable, Sendable {
        case key = "KEY", iban = "IBAN", card = "CARD", cvv = "CVV", expiry = "EXPIRY"
        case password = "PASSWORD", pin = "PIN", code = "CODE", swift = "SWIFT"
        case ifsc = "IFSC", account = "ACCOUNT"
    }

    /// Masks one text.
    static func mask(_ text: String) -> MaskedText {
        var masker = Session()
        return MaskedText(text: masker.mask(text), values: masker.values)
    }

    /// Masks several texts with one numbering (a copied message and a draft),
    /// so one `MaskedText` restores results that mix them.
    struct Session {
        private(set) var values: [String: String] = [:]
        private var byValue: [String: String] = [:]
        private var counts: [Kind: Int] = [:]

        mutating func mask(_ text: String) -> String {
            let found = SensitiveDataMasker.find(in: text)
            guard !found.isEmpty else { return text }
            var output = text
            // Number them in reading order, replace from the end.
            var placeholders: [(Range<String.Index>, String)] = []
            for (range, kind) in found {
                let value = String(text[range])
                let key = "\(kind.rawValue)|\(value)"
                let placeholder: String
                if let existing = byValue[key] {
                    placeholder = existing
                } else {
                    counts[kind, default: 0] += 1
                    placeholder = "[\(kind.rawValue)_\(counts[kind]!)]"
                    byValue[key] = placeholder
                    values[placeholder] = value
                }
                placeholders.append((range, placeholder))
            }
            for (range, placeholder) in placeholders.reversed() {
                output.replaceSubrange(range, with: placeholder)
            }
            return output
        }

        /// Restores results of everything masked in this session.
        var restorer: MaskedText { MaskedText(text: "", values: values) }
    }

    // MARK: - Detection

    /// Every sensitive value in the text, in reading order, without overlaps.
    static func find(in text: String) -> [(Range<String.Index>, Kind)] {
        var found: [(Range<String.Index>, Kind)] = []
        func add(_ range: Range<String.Index>, _ kind: Kind) {
            guard !found.contains(where: { $0.0.overlaps(range) }) else { return }
            found.append((range, kind))
        }
        let ns = text as NSString
        let all = NSRange(location: 0, length: ns.length)
        for rule in rules {
            for match in rule.regex.matches(in: text, range: all) {
                let nsRange = match.numberOfRanges > 1 && match.range(at: 1).location != NSNotFound
                    ? match.range(at: 1) : match.range
                guard let range = Range(nsRange, in: text) else { continue }
                guard let checked = rule.check(text, range) else { continue }
                add(checked, rule.kind)
            }
        }
        return found.sorted { $0.0.lowerBound < $1.0.lowerBound }
    }

    private struct Rule {
        let kind: Kind
        let regex: NSRegularExpression
        /// Validates (and may trim) the match; nil = not sensitive.
        let check: (String, Range<String.Index>) -> Range<String.Index>?
    }

    private static func rule(_ kind: Kind, _ pattern: String,
                             check: @escaping (String, Range<String.Index>) -> Range<String.Index>? = { _, r in r }) -> Rule {
        // The patterns are fixed, so this can't fail at run time.
        Rule(kind: kind, regex: try! NSRegularExpression(pattern: pattern), check: check)
    }

    /// Value labels, case-insensitive. A label then up to a few non-digit
    /// characters ("A/C no: ", "number is ") then the value.
    private static let gap = #"[^\n\d]{0,20}?"#

    private static let rules: [Rule] = [
        // API keys and tokens: OpenAI, Anthropic, Google (AIza and the newer AQ.
        // Gemini keys, which may hold dots but never end in one), GitHub, Slack, AWS, Stripe.
        rule(.key, #"\b(?:sk-(?:proj-|ant-)?[A-Za-z0-9_\-]{20,}|[sr]k_live_[A-Za-z0-9]{16,}|AIza[0-9A-Za-z_\-]{35}|AQ\.[0-9A-Za-z_\-.]{25,}[0-9A-Za-z_\-]|gh[pousr]_[A-Za-z0-9]{36,}|xox[abprs]-[A-Za-z0-9\-]{10,}|AKIA[0-9A-Z]{16})"#),
        // IBAN, any country (written in groups of four or as one block).
        rule(.iban, #"(?i)\b[A-Z]{2}\d{2}(?: ?[A-Z0-9]{4}){2,7}(?: ?[A-Z0-9]{1,3})?\b"#, check: ibanCheck),
        // Card numbers: 13-19 digits, spaces or dashes allowed, Luhn-valid.
        rule(.card, #"(?<![\d\-])(?:\d[ \-]?){12,18}\d(?![\d])"#, check: cardCheck),
        rule(.cvv, #"(?i)\b(?:cvv2?|cvc2?|csc|cid|card\s*security\s*code)\b"# + gap + #"(\d{3,4})\b"#),
        rule(.expiry, #"(?i)\b(?:exp(?:\.|iry|iration|ires)?(?:\s*date)?|valid\s*(?:thru|through|till|until))\b[^\n\d]{0,8}?((?:0?[1-9]|1[0-2])\s*[/\-.]\s*(?:\d{4}|\d{2}))\b"#),
        // Passwords after a label: "password: …", "pwd …", "my password is …".
        rule(.password, #"(?i)\b(?:password|passwd|pwd|passphrase|passcode)\b\s*(?:is\b|=|:)?\s*[:=]?\s*([^\s]{2,63}[^\s.,;!?)\]"'])"#),
        rule(.pin, #"(?i)\b(?:pin|mpin|atm\s*pin|pin\s*code)\b"# + gap + #"(\d{4,8})\b"#),
        // One-time codes: "OTP 482913", "your verification code is 4829".
        rule(.code, #"(?i)\b(?:otp|one[\s\-]*time\s*(?:code|password|pin)|verification\s*code|security\s*code|auth(?:entication)?\s*code|login\s*code|confirmation\s*code|2fa\s*code|code)\b"# + gap + #"(\d{4,8})\b"#),
        rule(.code, #"(?i)\b(\d{4,8})\b(?=[^\n\d]{0,12}\b(?:is|as)\s+(?:your|the)\b[^\n\d]{0,25}\b(?:code|otp|pin|password)\b)"#),
        // SWIFT / BIC after its label (8 or 11 characters, upper case).
        rule(.swift, #"(?i:\b(?:swift|bic)(?:\s*code)?\b)[^\n\w]{0,8}([A-Z]{6}[A-Z0-9]{2}(?:[A-Z0-9]{3})?)\b"#),
        // Indian IFSC: four letters, a zero, six letters or digits. Distinct enough alone.
        rule(.ifsc, #"\b[A-Z]{4}0[A-Z0-9]{6}\b"#),
        // Account numbers next to a label, any country: account, a/c, routing (US),
        // transit (CA), sort code (UK), BSB (AU), branch code, CLABE (MX), CBU/CVU (AR),
        // agência/conta (BR), Kontonummer/BLZ (DE), numéro de compte (FR)…
        rule(.account, #"(?i)\b(?:a/?c|acc(?:oun)?t|acct|account|accnt|bank|routing|aba|transit|sort\s*code|bsb|branch\s*code|clabe|cbu|cvu|conta|ag[eê]ncia|cuenta|compte|konto(?:nummer)?|blz|rekening|giro|swift|iban|beneficiary|upi|ifsc)\b"# + gap + #"(\d[\d \-]{3,32}\d)\b"#, check: accountCheck),
    ]

    // MARK: Checks

    private static func digits(_ s: Substring) -> [Int] {
        s.compactMap { $0.wholeNumberValue }
    }

    private static func luhn(_ d: [Int]) -> Bool {
        var sum = 0
        for (i, digit) in d.reversed().enumerated() {
            if i % 2 == 1 {
                let doubled = digit * 2
                sum += doubled > 9 ? doubled - 9 : doubled
            } else {
                sum += digit
            }
        }
        return sum % 10 == 0
    }

    private static func cardCheck(_ text: String, _ range: Range<String.Index>) -> Range<String.Index>? {
        let d = digits(text[range])
        guard (13...19).contains(d.count), luhn(d), Set(d).count > 1 else { return nil }
        // Card networks start with 2-6 or 8 (Mir, Mastercard, Amex, Visa, Discover,
        // UnionPay, RuPay, JCB, Maestro, Verve…).
        guard let first = d.first, [2, 3, 4, 5, 6, 8].contains(first) else { return nil }
        return range
    }

    private static func accountCheck(_ text: String, _ range: Range<String.Index>) -> Range<String.Index>? {
        // Sort code and BSB are 6 digits; accounts are longer. Fewer is a count or a year.
        digits(text[range]).count >= 6 ? range : nil
    }

    /// ISO 13616: move the first four characters to the end, letters to
    /// numbers (A=10…), the whole number mod 97 must be 1. Trims a word the
    /// pattern took after the IBAN.
    private static func ibanCheck(_ text: String, _ range: Range<String.Index>) -> Range<String.Index>? {
        var end = range.upperBound
        while end > range.lowerBound {
            let candidate = text[range.lowerBound..<end]
            let compact = candidate.filter { $0 != " " }.uppercased()
            if (15...34).contains(compact.count), mod97(compact) == 1 { return range.lowerBound..<end }
            // Drop the last character (and a space before it) and try again.
            end = text.index(before: end)
            while end > range.lowerBound, text[text.index(before: end)] == " " { end = text.index(before: end) }
            if text.distance(from: range.lowerBound, to: end) < 15 { break }
        }
        return nil
    }

    private static func mod97(_ iban: String) -> Int {
        let rearranged = iban.dropFirst(4) + iban.prefix(4)
        var remainder = 0
        for ch in rearranged {
            guard let value = ch.isNumber ? ch.wholeNumberValue
                    : (ch.asciiValue.map { Int($0) - 55 }) else { return -1 }
            for digit in String(value) {
                remainder = (remainder * 10 + digit.wholeNumberValue!) % 97
            }
        }
        return remainder
    }
}
