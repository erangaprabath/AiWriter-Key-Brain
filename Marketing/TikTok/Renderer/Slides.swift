//
//  Slides.swift
//  Key Brain — TikTok photo slideshows (carousels)
//
//  Still 1080×1920 PNGs to post with TikTok's photo mode. Words stay inside
//  Canvas.safe, clear of TikTok's caption and buttons.
//
//  Use:  render slides boss-en <folder>   (also boss-ja, boss-es, boss-fr, boss-ar)
//
//  "6 things your boss says that secretly mean something else": a hook cover,
//  six office phrases (the phrase stays English, its meaning is in the viewer's
//  language), then Key Brain's Simplify doing it for any message.
//

import SwiftUI

enum Slides {
    struct Phrase {
        let english: String
        let meaning: [String: String]   // language code → meaning
    }

    struct Copy {
        let pill: String
        let cover: [String]     // white line, violet line
        let tease: String       // teases a later slide, makes people swipe
        let says: String
        let means: String
        let ctaTitle: String
        let ctaSub: String
    }

    static let phrases: [Phrase] = [
        Phrase(english: "Kindly revert at the earliest.", meaning: [
            "en": "Reply to me soon.",
            "ja": "早めに返信してね。",
            "es": "Respóndeme pronto.",
            "fr": "Réponds-moi vite.",
            "ar": "رد عليّ في أقرب وقت."]),
        Phrase(english: "Per my last email…", meaning: [
            "en": "You didn't read my email. 😬",
            "ja": "前のメール、読んでないよね？😬",
            "es": "No leíste mi correo. 😬",
            "fr": "Tu n'as pas lu mon mail. 😬",
            "ar": "أنت لم تقرأ رسالتي. 😬"]),
        Phrase(english: "Let's circle back on this.", meaning: [
            "en": "Let's talk later. (Maybe never.)",
            "ja": "また後で話そう。（たぶん話さない）",
            "es": "Lo hablamos luego. (O nunca.)",
            "fr": "On en reparle plus tard. (Ou jamais.)",
            "ar": "نتحدث لاحقًا. (أو أبدًا.)"]),
        Phrase(english: "Please expedite the deliverables.", meaning: [
            "en": "Finish the work faster.",
            "ja": "急いで仕上げて。",
            "es": "Termina el trabajo más rápido.",
            "fr": "Finis le travail plus vite.",
            "ar": "أنهِ العمل بسرعة."]),
        Phrase(english: "Going forward, please loop me in.", meaning: [
            "en": "From now on, add me to the emails.",
            "ja": "今後はメールに私も入れて。",
            "es": "A partir de ahora, ponme en copia.",
            "fr": "Désormais, mets-moi en copie.",
            "ar": "من الآن، أضفني إلى الرسائل."]),
        Phrase(english: "Let's take this offline.", meaning: [
            "en": "Not here. Let's talk in private.",
            "ja": "ここではなく、個別に話そう。",
            "es": "Aquí no. Hablemos en privado.",
            "fr": "Pas ici. Parlons-en en privé.",
            "ar": "ليس هنا. لنتحدث على انفراد."]),
    ]

    static let copy: [String: Copy] = [
        "en": Copy(pill: "Office English", cover: ["6 things your boss says", "that secretly mean something else 😬"],
                   tease: "#2 is passive-aggressive 💀  Swipe →", says: "Boss says", means: "It means",
                   ctaTitle: "Got a message you don't get?", ctaSub: "Copy it → tap Simplify"),
        "ja": Copy(pill: "ビジネス英語", cover: ["上司がよく使う英語6つ、", "実は別の意味です 😬"],
                   tease: "②は遠回しな嫌味 💀  スワイプ →", says: "上司の英語", means: "本当の意味",
                   ctaTitle: "意味がわからないメッセージ？", ctaSub: "コピー →「やさしく」をタップ"),
        "es": Copy(pill: "Inglés de oficina", cover: ["6 frases de tu jefe", "que en secreto significan otra cosa 😬"],
                   tease: "La #2 es pasivo-agresiva 💀  Desliza →", says: "Tu jefe dice", means: "Significa",
                   ctaTitle: "¿Un mensaje que no entiendes?", ctaSub: "Cópialo → toca Simplificar"),
        "fr": Copy(pill: "Anglais de bureau", cover: ["6 phrases de ton boss", "qui veulent secrètement dire autre chose 😬"],
                   tease: "La n°2 est passive-agressive 💀  Glisse →", says: "Ton boss dit", means: "Ça veut dire",
                   ctaTitle: "Un message que tu ne comprends pas ?", ctaSub: "Copie-le → touche Simplifier"),
        "ar": Copy(pill: "إنجليزية العمل", cover: ["٦ عبارات يقولها مديرك", "تعني في الحقيقة شيئًا آخر 😬"],
                   tease: "رقم ٢ فيها سخرية خفية 💀  اسحب ←", says: "مديرك يقول", means: "المعنى",
                   ctaTitle: "رسالة لم تفهمها؟", ctaSub: "انسخها ← اضغط تبسيط"),
    ]

    /// Slideshow id ("boss-ja") → its slides, in order.
    static func slides(for id: String) -> [AnyView]? {
        let parts = id.split(separator: "-")
        guard parts.count == 2, parts[0] == "boss",
              let c = copy[String(parts[1])],
              let lang = Episode11.languages.first(where: { $0.code == parts[1] }) else { return nil }
        var views: [AnyView] = [AnyView(cover(c, lang))]
        for (index, phrase) in phrases.enumerated() {
            views.append(AnyView(phraseSlide(phrase, number: index + 1, c, lang)))
        }
        views.append(AnyView(cta(c, lang)))
        return views
    }

    // MARK: - Parts

    private static func direction(_ lang: Episode11.Copy) -> LayoutDirection {
        lang.rtl ? .rightToLeft : .leftToRight
    }

    private static func background(_ seed: Double) -> some View {
        InkBackground(t: seed).frame(width: Canvas.width, height: Canvas.height)
    }

    private static func heading(_ text: String, size: CGFloat, color: Color = Ink.text) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy))
            .foregroundStyle(color)
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
    }

    private static func brandRow(size: CGFloat) -> some View {
        HStack(spacing: size * 0.28) {
            BrandMark(size: size)
            Text("Key Brain")
                .font(.system(size: size * 0.5, weight: .heavy))
                .fontWidth(.expanded)
                .foregroundStyle(Ink.text)
        }
    }

    // MARK: - Slides

    static func cover(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack {
            background(0.6)
            SafeLayer {
                VStack(alignment: .leading, spacing: 30) {
                    Pill(text: c.pill)
                    heading(c.cover[0], size: 100)
                    heading(c.cover[1], size: 80, color: Ink.violetBright)
                    Spacer().frame(height: 40)
                    Text(c.tease)
                        .font(.system(size: 44, weight: .bold))
                        .foregroundStyle(Ink.text)
                        .padding(.horizontal, 28)
                        .padding(.vertical, 16)
                        .background(Ink.raised, in: Capsule())
                }
            }
            .environment(\.layoutDirection, direction(lang))
        }
    }

    static func phraseSlide(_ phrase: Phrase, number: Int, _ c: Copy, _ lang: Episode11.Copy) -> some View {
        let meaning = phrase.meaning[lang.code] ?? phrase.meaning["en"]!
        return ZStack {
            background(1.5 + Double(number) * 0.7)
            SafeLayer {
                VStack(alignment: .leading, spacing: 0) {
                    Pill(text: "\(number)/\(phrases.count)", color: Ink.raised)
                    Spacer()
                    Text(c.says)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(Ink.muted)
                        .padding(.bottom, 20)
                    // The boss's words: a chat bubble, always English, left to right.
                    Text(phrase.english)
                        .font(.system(size: 64, weight: .bold))
                        .foregroundStyle(Ink.paperText)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 32)
                        .background(Ink.paper, in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                        .environment(\.layoutDirection, .leftToRight)
                    Text("↓")
                        .font(.system(size: 90, weight: .heavy))
                        .foregroundStyle(Ink.violet)
                        .padding(.vertical, 26)
                        .padding(.horizontal, 30)
                    Text(c.means)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundStyle(Ink.muted)
                        .padding(.bottom, 14)
                    heading(meaning, size: 86, color: Ink.violetBright)
                    Spacer()
                    brandRow(size: 64).opacity(0.85)
                }
            }
            .environment(\.layoutDirection, direction(lang))
        }
    }

    static func cta(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = Episode11.jargon
        state.incomingCopied = true
        state.simplified = Episode11.simple
        state.simplifiedProgress = 1
        return ZStack {
            background(7)
            SafeLayer(alignment: .top) {
                VStack(alignment: .leading, spacing: 18) {
                    brandRow(size: 84)
                    Spacer().frame(height: 10)
                    heading(c.ctaTitle, size: 66)
                    heading(c.ctaSub, size: 56, color: Ink.violetBright)
                    Text(lang.tagline)
                        .font(.system(size: 34, weight: .semibold))
                        .foregroundStyle(Ink.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .environment(\.layoutDirection, direction(lang))
            PhoneMock(state: state)
                .scaleEffect(1.12)
                .position(x: Canvas.safe.midX, y: 1190)
        }
    }
}
