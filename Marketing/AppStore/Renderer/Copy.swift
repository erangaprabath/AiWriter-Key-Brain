//
//  Copy.swift
//  Key Brain — App Store screenshot renderer
//
//  Text in the poster's language (POSTER_LANG=en|ja|…). T("English") gives
//  the marketing line from the table below, or else the app's own
//  translation from Localization/tr/<lang>.json (tool names, buttons…), so
//  the posters say exactly what the app says. English is the key.
//

import Foundation

enum PosterLanguage {
    nonisolated(unsafe) static var code = ProcessInfo.processInfo.environment["POSTER_LANG"] ?? "en"

    nonisolated(unsafe) private static var appStrings: [String: String] = load()

    static func reload() { appStrings = load() }

    private static func load() -> [String: String] {
        let url = URL(fileURLWithPath: "Localization/tr/\(code).json")
        guard code != "en", let data = try? Data(contentsOf: url),
              let table = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { return [:] }
        return table
    }

    static func appString(_ english: String) -> String? {
        appStrings["Core/Localizable.xcstrings|\(english)"]
    }
}

/// The poster text for `english` in the current poster language.
func T(_ english: String) -> String {
    guard PosterLanguage.code != "en" else { return english }
    return Marketing.copy[PosterLanguage.code]?[english] ?? PosterLanguage.appString(english) ?? english
}

/// One headline: line 1, then line 2 as prefix + [highlight] + suffix.
struct HeadlineCopy {
    let line1: String
    var prefix = ""
    let highlight: String
    var suffix = ""
    let subtitle: String
}

enum Marketing {

    /// Headlines differ in word order between languages, so each language
    /// gets its own whole headline.
    static func headline(_ id: String) -> HeadlineCopy {
        (headlines[PosterLanguage.code] ?? headlines["en"]!)[id] ?? headlines["en"]![id]!
    }

    static let headlines: [String: [String: HeadlineCopy]] = [
        "en": [
            "hero": HeadlineCopy(line1: "Type in your language.", prefix: "Send ", highlight: "perfect English",
                                 subtitle: "The AI keyboard that turns how you type into clear English"),
            "languages": HeadlineCopy(line1: "Works the way", prefix: "you ", highlight: "really type",
                                      subtitle: "Type your language in English letters. Get natural English back."),
            "onetap": HeadlineCopy(line1: "Fix any message", prefix: "in ", highlight: "one tap",
                                   subtitle: "Rewrites right where you type, with one-tap Undo"),
            "replies": HeadlineCopy(line1: "Reply in", highlight: "perfect English",
                                    subtitle: "Copy a message, tap Reply, and pick a ready answer"),
            "ownkey": HeadlineCopy(line1: "Use your own", highlight: "AI key",
                                   subtitle: "Add a Google Gemini or ChatGPT key and pick the model"),
            "switch": HeadlineCopy(line1: "Switch AI", prefix: "in ", highlight: "one tap",
                                   subtitle: "Key Brain AI, Gemini or ChatGPT, right from the keyboard"),
            "tones": HeadlineCopy(line1: "Sound exactly", highlight: "how you mean",
                                  subtitle: "8 tones, from formal to friendly"),
            "tools": HeadlineCopy(line1: "Every writing tool", prefix: "in ", highlight: "one place",
                                  subtitle: "Improve, rephrase, summarize and more"),
            "humanize": HeadlineCopy(line1: "Make AI text", prefix: "sound ", highlight: "human",
                                     subtitle: "Natural rhythm and everyday words"),
            "setup": HeadlineCopy(line1: "Set up in", highlight: "seconds",
                                  subtitle: "Then use it in every app you type in"),
        ],
        "ja": [
            "hero": HeadlineCopy(line1: "日本語で入力。", highlight: "完璧な英語", suffix: "で送信。",
                                 subtitle: "いつもの書き方を、自然でわかりやすい英語に変えるAIキーボード"),
            "languages": HeadlineCopy(line1: "ローマ字で打っても", highlight: "自然な英語に",
                                      subtitle: "母国語をローマ字で入力するだけ。自然な英語になって返ってきます。"),
            "onetap": HeadlineCopy(line1: "どんなメッセージも", highlight: "ワンタップ", suffix: "で修正",
                                   subtitle: "入力した場所でそのまま書き直し。取り消しもワンタップ。"),
            "replies": HeadlineCopy(line1: "返信も", highlight: "完璧な英語", suffix: "で",
                                    subtitle: "メッセージをコピーして「返信」をタップ。すぐ送れる返信を選ぶだけ。"),
            "ownkey": HeadlineCopy(line1: "自分の", highlight: "AIキー", suffix: "も使える",
                                   subtitle: "Google GeminiやChatGPTのキーを追加して、モデルを選べます"),
            "switch": HeadlineCopy(line1: "AIの切り替えも", highlight: "ワンタップ",
                                   subtitle: "Key Brain AI、Gemini、ChatGPTをキーボードからすぐに"),
            "tones": HeadlineCopy(line1: "伝えたい", highlight: "ニュアンス", suffix: "で",
                                  subtitle: "フォーマルからフレンドリーまで、8つのトーン"),
            "tools": HeadlineCopy(line1: "書くためのツールが", highlight: "ひとつに",
                                  subtitle: "改善、言い換え、要約などがそろっています"),
            "humanize": HeadlineCopy(line1: "AIっぽい文章を", highlight: "人間らしく",
                                     subtitle: "自然なリズムと、ふだんの言葉で"),
            "setup": HeadlineCopy(line1: "設定は", highlight: "数秒", suffix: "で完了",
                                  subtitle: "あとは、文字を入力するすべてのアプリで使えます"),
        ],
    ]

    /// Stickers, card labels and other marketing lines. App wording (tool
    /// names, "Connected"…) comes from the app's translations instead.
    static let copy: [String: [String: String]] = [
        "ja": [
            "You type": "入力した文",
            "Perfect English": "完璧な英語",
            "9+ languages": "9言語以上に対応",
            "and many more": "ほかにも多数",
            "Before": "修正前",
            "After": "修正後",
            "Undo anytime": "いつでも取り消せる",
            "3 replies, 1 tap": "ワンタップで3つの返信",
            "Any chat app": "どのチャットアプリでも",
            "Stays on your iPhone": "キーはiPhoneの中だけ",
            "You wrote": "入力した文",
            "Sounds like AI": "AIっぽい文章",
            "Sounds like you": "あなたらしい文章",
            "Everyday words": "ふだんの言葉",
            "Same meaning": "意味はそのまま",
            "Add the keyboard": "キーボードを追加",
            "Tap 🌐 and type": "🌐をタップして入力",
            // Own Key screen mock-up (lines the app doesn't have word for word).
            "AI TOOLS USE": "AIツールの利用先",
            "CHOOSE A MODEL": "モデルを選択",
            "API KEY": "APIキー",
            "Fastest": "最速",
            "Best writing": "文章が得意",
            "Checked and working": "確認済み・利用中",
            "Replace": "置き換え",
            "Your key stays on your iPhone, in the Keychain.": "キーはiPhoneのキーチェーンにだけ保存されます。",
        ],
    ]

    /// What the hero's "You type" card shows: how people of this language type.
    static var heroTyped: String {
        switch PosterLanguage.code {
        case "ja": return "明日は会社に行けないから、会議はオンラインにしよう"
        default: return "mata heta office enna bæ, meeting eka online karamu"
        }
    }

    /// A language's name in the poster language, e.g. "シンハラ語".
    static func languageName(_ code: String, english: String) -> String {
        guard PosterLanguage.code != "en" else { return english }
        return Locale(identifier: PosterLanguage.code).localizedString(forLanguageCode: code) ?? english
    }
}
