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
                                  subtitle: "11 tones, from formal to romantic"),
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
                                  subtitle: "フォーマルからロマンチックまで、11のトーン"),
            "tools": HeadlineCopy(line1: "書くためのツールが", highlight: "ひとつに",
                                  subtitle: "改善、言い換え、要約などがそろっています"),
            "humanize": HeadlineCopy(line1: "AIっぽい文章を", highlight: "人間らしく",
                                     subtitle: "自然なリズムと、ふだんの言葉で"),
            "setup": HeadlineCopy(line1: "設定は", highlight: "数秒", suffix: "で完了",
                                  subtitle: "あとは、文字を入力するすべてのアプリで使えます"),
        ],
        "ar": [
            "hero": HeadlineCopy(line1: "اكتب بلغتك.", prefix: "وأرسل ", highlight: "إنجليزية مثالية",
                                 subtitle: "لوحة مفاتيح بالذكاء الاصطناعي تحوّل طريقتك في الكتابة إلى إنجليزية واضحة"),
            "languages": HeadlineCopy(line1: "تعمل بطريقتك", highlight: "الحقيقية في الكتابة",
                                      subtitle: "اكتب لغتك بحروف إنجليزية، واحصل على إنجليزية طبيعية."),
            "onetap": HeadlineCopy(line1: "صحّح أي رسالة", highlight: "بلمسة واحدة",
                                   subtitle: "إعادة كتابة في مكانها، مع تراجع بلمسة واحدة"),
            "replies": HeadlineCopy(line1: "ردّ", highlight: "بإنجليزية مثالية",
                                    subtitle: "انسخ الرسالة، واضغط «رد»، واختر ردًا جاهزًا"),
            "ownkey": HeadlineCopy(line1: "استخدم مفتاحك", highlight: "للذكاء الاصطناعي",
                                   subtitle: "أضف مفتاح Google Gemini أو ChatGPT واختر النموذج"),
            "switch": HeadlineCopy(line1: "بدّل الذكاء الاصطناعي", highlight: "بلمسة واحدة",
                                   subtitle: "Key Brain AI أو Gemini أو ChatGPT من لوحة المفاتيح مباشرة"),
            "tones": HeadlineCopy(line1: "تكلّم", highlight: "بالنبرة التي تريدها",
                                  subtitle: "11 نبرة، من الرسمية إلى الرومانسية"),
            "tools": HeadlineCopy(line1: "كل أدوات الكتابة", highlight: "في مكان واحد",
                                  subtitle: "تحسين وإعادة صياغة وتلخيص والمزيد"),
            "humanize": HeadlineCopy(line1: "اجعل نص الذكاء الاصطناعي", highlight: "بشريًا",
                                     subtitle: "إيقاع طبيعي وكلمات يومية"),
            "setup": HeadlineCopy(line1: "الإعداد في", highlight: "ثوانٍ",
                                  subtitle: "ثم استخدمه في كل تطبيق تكتب فيه"),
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
        "ar": [
            "You type": "ما تكتبه",
            "Perfect English": "إنجليزية مثالية",
            "9+ languages": "أكثر من 9 لغات",
            "and many more": "وغيرها الكثير",
            "Before": "قبل",
            "After": "بعد",
            "Undo anytime": "تراجع في أي وقت",
            "3 replies, 1 tap": "3 ردود بلمسة واحدة",
            "Any chat app": "أي تطبيق دردشة",
            "Stays on your iPhone": "يبقى على الـ iPhone",
            "You wrote": "ما كتبته",
            "Sounds like AI": "يبدو كذكاء اصطناعي",
            "Sounds like you": "يبدو مثلك",
            "Everyday words": "كلمات يومية",
            "Same meaning": "المعنى نفسه",
            "Add the keyboard": "أضف لوحة المفاتيح",
            "Tap 🌐 and type": "اضغط 🌐 واكتب",
            "AI TOOLS USE": "أدوات الذكاء الاصطناعي تستخدم",
            "CHOOSE A MODEL": "اختر النموذج",
            "API KEY": "مفتاح API",
            "Fastest": "الأسرع",
            "Best writing": "الأفضل كتابةً",
            "Checked and working": "تم التحقق ويعمل",
            "Replace": "استبدال",
            "Your key stays on your iPhone, in the Keychain.": "يبقى مفتاحك على الـ iPhone في سلسلة المفاتيح.",
        ],
    ]

    /// What the hero's "You type" card shows: how people of this language type.
    static var heroTyped: String {
        switch PosterLanguage.code {
        case "ja": return "明日は会社に行けないから、会議はオンラインにしよう"
        case "ar": return "bokra ma a2dar aji el maktab, nkhalli el meeting online?"
        default: return "mata heta office enna bæ, meeting eka online karamu"
        }
    }

    /// A language's name in the poster language, e.g. "シンハラ語".
    static func languageName(_ code: String, english: String) -> String {
        guard PosterLanguage.code != "en" else { return english }
        return Locale(identifier: PosterLanguage.code).localizedString(forLanguageCode: code) ?? english
    }
}
