//
//  EnglishSpelling.swift
//  AiWriter — Core/Domain/Models
//
//  Which English spelling results use: US ("color", "organize"), UK and
//  Australian ("colour", "organise"), or Canadian ("colour", "organize").
//  UK, Canadian and Australian users gave competitors 1-star reviews for
//  "correcting" their spelling to American (see complaints.md).
//
//  It's applied in three places:
//  - the instructions sent with the user's own AI key (RefinePrompts),
//  - every AI result, through `SpellingConverter` (Key Brain AI's server
//    keeps its own instructions, so the app fixes the spelling afterwards),
//  - the keyboard's word suggestions and "Fix" hint (WordSuggestions).
//

import Foundation

nonisolated enum EnglishSpelling: String, CaseIterable, Identifiable, Sendable {
    case american, british, canadian, australian

    var id: String { rawValue }

    /// The spelling for the iPhone's region: Canada and Australia have their
    /// own, the US and its territories use American, and every other region
    /// uses British, as most English-speaking countries outside North America do.
    static func forRegion(_ region: String?) -> EnglishSpelling {
        switch region?.uppercased() {
        case "CA": return .canadian
        case "AU": return .australian
        case "US", "PR", "GU", "VI", "AS", "MP", "UM", "PH", "LR": return .american
        default: return .british
        }
    }

    static var forCurrentRegion: EnglishSpelling { forRegion(Locale.current.region?.identifier) }

    /// Short name for a settings row ("UK").
    var shortName: String {
        switch self {
        case .american:   return String(localized: "US", comment: "English spelling option: American")
        case .british:    return String(localized: "UK", comment: "English spelling option: British")
        case .canadian:   return String(localized: "Canada", comment: "English spelling option: Canadian")
        case .australian: return String(localized: "Australia", comment: "English spelling option: Australian")
        }
    }

    /// A menu option with examples ("UK · colour, organise").
    var optionTitle: String {
        switch self {
        case .american:   return String(localized: "US · color, organize", comment: "English spelling option with example words; keep the example words in English")
        case .british:    return String(localized: "UK · colour, organise", comment: "English spelling option with example words; keep the example words in English")
        case .canadian:   return String(localized: "Canada · colour, organize", comment: "English spelling option with example words; keep the example words in English")
        case .australian: return String(localized: "Australia · colour, organise", comment: "English spelling option with example words; keep the example words in English")
        }
    }

    /// The UITextChecker dictionary for the keyboard's suggestions.
    var checkerLanguage: String {
        switch self {
        case .american:   return "en_US"
        case .british:    return "en_GB"
        case .canadian:   return "en_CA"
        case .australian: return "en_AU"
        }
    }

    /// The rule added to the instructions sent with the user's own key.
    var promptRule: String {
        switch self {
        case .american:
            return "Use American English spelling (color, organize, center, traveled, gray, mom)."
        case .british:
            return "Use British English spelling (colour, organise, centre, travelled, grey, mum, defence), never American spelling."
        case .canadian:
            return "Use Canadian English spelling (colour, centre, travelled, grey, cheque, defence, but organize and realize with z), never American spelling."
        case .australian:
            return "Use Australian English spelling (colour, organise, centre, travelled, grey, mum, defence), never American spelling."
        }
    }
}

/// Turns American spellings in an AI result into the chosen spelling. Only
/// words with one clear spelling are changed ("color" → "colour"); words whose
/// spelling depends on the meaning ("program", "check", "tire", "meter",
/// "practice", "license") are left as the AI wrote them.
nonisolated enum SpellingConverter {

    static func convert(_ text: String, to spelling: EnglishSpelling) -> String {
        guard spelling != .american else { return text }
        let table = spelling == .canadian ? canadian : british
        var result = ""
        result.reserveCapacity(text.utf16.count)
        // Leave links and email addresses alone.
        for (index, chunk) in text.split(separator: " ", omittingEmptySubsequences: false).enumerated() {
            if index > 0 { result.append(" ") }
            if chunk.contains("://") || chunk.contains("@") || chunk.lowercased().hasPrefix("www.") {
                result.append(contentsOf: chunk)
            } else {
                result.append(convertWords(in: chunk, table: table))
            }
        }
        return result
    }

    private static func convertWords(in chunk: Substring, table: [String: String]) -> String {
        var output = ""
        var word = ""
        func flush() {
            guard !word.isEmpty else { return }
            if let replacement = table[word.lowercased()] {
                output.append(matchingCase(of: word, replacement))
            } else {
                output.append(word)
            }
            word = ""
        }
        for character in chunk {
            if character.isASCII && character.isLetter {
                word.append(character)
            } else {
                flush()
                output.append(character)
            }
        }
        flush()
        return output
    }

    /// "COLOR" → "COLOUR", "Color" → "Colour", "color" → "colour".
    private static func matchingCase(of original: String, _ replacement: String) -> String {
        if original.count > 1, original == original.uppercased() { return replacement.uppercased() }
        if let first = original.first, first.isUppercase {
            return replacement.prefix(1).uppercased() + replacement.dropFirst()
        }
        return replacement
    }

    // MARK: - Word lists

    /// color → colour, with the forms that keep the u in British spelling.
    /// (Not "-ous", "-ary", "-ious": humorous, honorary, laborious have no u.)
    private static let ourWords = [
        "color", "flavor", "honor", "humor", "labor", "neighbor", "favor", "behavior", "harbor",
        "rumor", "savor", "vapor", "vigor", "endeavor", "armor", "odor", "parlor", "splendor", "valor",
    ]
    private static let ourSuffixes = [
        "", "s", "ed", "ing", "ful", "fully", "less", "able", "ably", "ite", "ites", "hood", "hoods",
        "ly", "al", "er", "ers", "ist", "ists", "y",
    ]

    /// organize → organise (UK and Australia; Canada keeps the z).
    private static let izeStems = [
        "organ", "real", "recogn", "apolog", "priorit", "final", "custom", "emphas", "summar",
        "minim", "maxim", "optim", "critic", "memor", "categor", "author", "special", "util",
        "character", "standard", "visual", "familiar", "personal", "normal", "central", "global",
        "modern", "symbol", "sympath", "harmon", "agon", "fantas", "general", "legal", "local",
        "mobil", "neutral", "colon", "civil", "theor", "jeopard", "monopol", "patron", "vandal",
        "fertil", "steril", "synchron", "subsid", "hospital", "capital", "industrial", "commercial",
        "digit", "energ", "item", "moistur", "revolution", "scrutin", "stabil", "tranquil",
    ]
    private static let izeSuffixes: [(us: String, uk: String)] = [
        ("ize", "ise"), ("izes", "ises"), ("ized", "ised"), ("izing", "ising"),
        ("izer", "iser"), ("izers", "isers"), ("ization", "isation"), ("izations", "isations"),
    ]

    /// analyze → analyse (UK and Australia).
    private static let yzeWords: [String: String] = [
        "analyze": "analyse", "analyzes": "analyses", "analyzed": "analysed", "analyzing": "analysing",
        "paralyze": "paralyse", "paralyzed": "paralysed", "paralyzing": "paralysing",
        "catalyze": "catalyse", "catalyzed": "catalysed",
    ]

    /// center → centre (UK, Canada and Australia). Not "meter": a gas meter
    /// is a meter everywhere.
    private static let reWords: [String: String] = [
        "center": "centre", "centers": "centres", "centered": "centred", "centering": "centring",
        "theater": "theatre", "theaters": "theatres", "liter": "litre", "liters": "litres",
        "fiber": "fibre", "fibers": "fibres", "caliber": "calibre", "somber": "sombre",
        "luster": "lustre", "meager": "meagre", "saber": "sabre", "specter": "spectre",
        "centimeter": "centimetre", "centimeters": "centimetres", "millimeter": "millimetre",
        "millimeters": "millimetres", "kilometer": "kilometre", "kilometers": "kilometres",
    ]

    /// traveled → travelled (UK, Canada and Australia).
    private static let doubledLWords: [String: String] = [
        "traveled": "travelled", "traveling": "travelling", "traveler": "traveller", "travelers": "travellers",
        "canceled": "cancelled", "canceling": "cancelling", "labeled": "labelled", "labeling": "labelling",
        "modeled": "modelled", "modeling": "modelling", "fueled": "fuelled", "fueling": "fuelling",
        "leveled": "levelled", "leveling": "levelling", "signaled": "signalled", "signaling": "signalling",
        "counselor": "counsellor", "counselors": "counsellors", "counseling": "counselling",
        "counseled": "counselled", "marvelous": "marvellous", "jewelry": "jewellery",
        "jeweler": "jeweller", "jewelers": "jewellers", "quarreled": "quarrelled",
        "dialed": "dialled", "dialing": "dialling", "totaled": "totalled", "totaling": "totalling",
        "woolen": "woollen", "enrollment": "enrolment", "enrollments": "enrolments",
        "fulfill": "fulfil", "fulfills": "fulfils", "fulfillment": "fulfilment", "skillful": "skilful",
        "willful": "wilful", "installment": "instalment", "installments": "instalments",
    ]

    /// Other words with one clear spelling outside the US (UK, Canada, Australia).
    private static let commonWords: [String: String] = [
        "gray": "grey", "grays": "greys", "grayish": "greyish",
        "defense": "defence", "defenses": "defences", "offense": "offence", "offenses": "offences",
        "pretense": "pretence", "catalog": "catalogue", "catalogs": "catalogues", "analog": "analogue",
        "mold": "mould", "molds": "moulds", "moldy": "mouldy", "molding": "moulding",
        "smolder": "smoulder", "smoldering": "smouldering", "plow": "plough", "plows": "ploughs",
        "pajamas": "pyjamas", "cozy": "cosy", "donut": "doughnut", "donuts": "doughnuts",
    ]

    /// Only British and Australian (Canada says "mom", "aluminum", "skeptical").
    private static let britishOnlyWords: [String: String] = [
        "mom": "mum", "moms": "mums", "mommy": "mummy", "aluminum": "aluminium",
        "skeptical": "sceptical", "skeptic": "sceptic", "skepticism": "scepticism",
        "aging": "ageing", "airplane": "aeroplane", "airplanes": "aeroplanes",
        "artifact": "artefact", "artifacts": "artefacts",
        "maneuver": "manoeuvre", "maneuvers": "manoeuvres", "estrogen": "oestrogen",
        "pediatric": "paediatric", "pediatrician": "paediatrician", "anemia": "anaemia",
        "anesthetic": "anaesthetic", "encyclopedia": "encyclopaedia", "diarrhea": "diarrhoea",
        "esthetic": "aesthetic",
    ]

    private static let canadian: [String: String] = {
        var table = commonWords
        table.merge(reWords) { $1 }
        table.merge(doubledLWords) { $1 }
        table.merge(ourTable) { $1 }
        return table
    }()

    private static let british: [String: String] = {
        var table = canadian
        table.merge(britishOnlyWords) { $1 }
        table.merge(yzeWords) { $1 }
        for stem in izeStems {
            for (us, uk) in izeSuffixes { table[stem + us] = stem + uk }
        }
        return table
    }()

    private static let ourTable: [String: String] = {
        var table: [String: String] = [:]
        for word in ourWords {
            let base = String(word.dropLast(2)) // "col"
            for suffix in ourSuffixes { table[word + suffix] = base + "our" + suffix }
        }
        // favorite → favourite (the "ite" suffix above), plus forms the suffixes miss.
        table["favorites"] = "favourites"
        table["honorable"] = "honourable"
        table["neighborly"] = "neighbourly"
        return table
    }()
}
