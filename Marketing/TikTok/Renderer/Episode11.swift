//
//  Episode11.swift
//  Key Brain — TikTok series "Translated in My Head", episode 11 (fix episode)
//
//  "Big words from the boss": a message full of big words → copy it, tap
//  Simplify, read it in plain English → reply in your own language, tap
//  ✦ To English, send. Both tools work on Key Brain AI, no key needed.
//
//  One version per language: `11` (English captions, Singlish reply),
//  `11-ja`, `11-es`, `11-fr`, `11-ar`. The boss's message and the English
//  results stay English in every version: that's the point of the video.
//  Captions, the typed reply and the phone's labels follow the language;
//  the phone's labels are the app's own translations.
//
//  Replies typed (all mean "OK, I'll finish it today and let you know"):
//    en  hari, mama ada iwara karala kiyannam          (Singlish)
//    ja  hai, kyou owarasete renraku shimasu           (romaji)
//    es  claro, lo termino hoy y le aviso
//    fr  d'accord, je le finis aujourd'hui et je vous préviens
//    ar  akeed, bkhalleha elyom w bakhabrak            (Arabizi)
//

import SwiftUI

enum Episode11 {
    /// Everything on screen that changes with the language.
    struct Copy {
        var code: String
        var rtl = false
        var hook: [String]          // two lines, then the big line
        var hookSize: CGFloat = 96
        var hookBigSize: CGFloat = 120
        var wait: String
        var copyTap: String
        var thatsAll: String
        var replyIn: String
        var tapToEnglish: String
        var perfect: String
        var done: String
        var end: [String]           // three lines
        var endSize: CGFloat = 72
        var tagline: String
        var reply: String           // what the user types
        var ui: PhoneUI
    }

    static let jargon = "Pursuant to our discussion, kindly expedite the deliverables and revert at the earliest."
    static let simple = "Please finish the work quickly and reply to me soon."
    static let english = "Sure, I'll finish it today and let you know."

    static let languages: [Copy] = [
        Copy(code: "en",
             hook: ["Your boss sends", "a message full of", "big words."],
             wait: "Wait… what? 🤔",
             copyTap: "Copy it. Tap Simplify 👇",
             thatsAll: "Oh. That's all? 😅",
             replyIn: "Reply in Singlish 👇",
             tapToEnglish: "Tap ✦ To English",
             perfect: "Perfect English ✨",
             done: "Understood + replied ⚡",
             end: ["Read it simple.", "Reply in your language.", "Send perfect English."],
             tagline: "AI keyboard for iPhone",
             reply: "hari, mama ada iwara karala kiyannam",
             ui: .english),
        Copy(code: "ja",
             hook: ["上司から届いた", "メッセージが…", "難解な英語。"],
             wait: "え…何て？🤔",
             copyTap: "コピー →「やさしく」👇",
             thatsAll: "え、それだけ？😅",
             replyIn: "ローマ字で返信 👇",
             tapToEnglish: "✦「英語に」をタップ",
             perfect: "完璧な英語に ✨",
             done: "理解して、すぐ返信 ⚡",
             end: ["やさしく読んで。", "自分の言葉で返信。", "完璧な英語で送信。"],
             tagline: "iPhone用AIキーボード",
             reply: "hai, kyou owarasete renraku shimasu",
             ui: PhoneUI(manager: "上司", online: "オンライン", copied: "コピーしました", message: "メッセージ",
                         inSimpleWords: "わかりやすく言うと", toEnglish: "英語に", applied: "「英語に」を適用しました",
                         undo: "取り消す", reply: "返信", simplify: "やさしく", translate: "翻訳",
                         friendly: "フレンドリー", space: "空白", returnKey: "改行")),
        Copy(code: "es",
             hook: ["Tu jefe te manda", "un mensaje lleno de", "palabras difíciles."],
             hookSize: 78,
             hookBigSize: 100,
             wait: "Espera… ¿qué? 🤔",
             copyTap: "Cópialo. Toca Simplificar 👇",
             thatsAll: "¿Eso es todo? 😅",
             replyIn: "Responde en español 👇",
             tapToEnglish: "Toca ✦ A inglés",
             perfect: "Inglés perfecto ✨",
             done: "Entendido y respondido ⚡",
             end: ["Léelo fácil.", "Responde en tu idioma.", "Envía inglés perfecto."],
             tagline: "Teclado con IA para iPhone",
             reply: "claro, lo termino hoy y le aviso",
             ui: PhoneUI(manager: "Jefe", online: "en línea", copied: "Copiado", message: "Mensaje",
                         inSimpleWords: "En palabras sencillas", toEnglish: "A inglés", applied: "A inglés aplicado",
                         undo: "Deshacer", reply: "Responder", simplify: "Simplificar", translate: "Traducir",
                         friendly: "Amable", space: "espacio", returnKey: "intro")),
        Copy(code: "fr",
             hook: ["Ton boss t'envoie", "un message plein de", "mots compliqués."],
             hookSize: 78,
             hookBigSize: 100,
             wait: "Attends… quoi ? 🤔",
             copyTap: "Copie-le. Touche Simplifier 👇",
             thatsAll: "C'est tout ? 😅",
             replyIn: "Réponds en français 👇",
             tapToEnglish: "Touche ✦ En anglais",
             perfect: "Anglais parfait ✨",
             done: "Compris et répondu ⚡",
             end: ["Lis-le simplement.", "Réponds dans ta langue.", "Envoie un anglais parfait."],
             endSize: 66,
             tagline: "Clavier IA pour iPhone",
             reply: "d'accord, je le finis aujourd'hui et je vous préviens",
             ui: PhoneUI(manager: "Manager", online: "en ligne", copied: "Copié", message: "Message",
                         inSimpleWords: "En mots simples", toEnglish: "En anglais", applied: "En anglais appliqué",
                         undo: "Annuler", reply: "Réponse", simplify: "Simplifier", translate: "Traduire",
                         friendly: "Amical", space: "espace", returnKey: "retour")),
        Copy(code: "ar", rtl: true,
             hook: ["مديرك يرسل لك", "رسالة مليئة", "بكلمات صعبة."],
             wait: "لحظة… ماذا؟ 🤔",
             copyTap: "انسخها واضغط تبسيط 👇",
             thatsAll: "هذا كل شيء؟ 😅",
             replyIn: "اكتب الرد بالعربيزي 👇",
             tapToEnglish: "اضغط ✦ إلى الإنجليزية",
             perfect: "إنجليزية مثالية ✨",
             done: "فهمت ورددت ⚡",
             end: ["اقرأها ببساطة.", "رد بلغتك.", "أرسلها بإنجليزية مثالية."],
             tagline: "لوحة مفاتيح بالذكاء الاصطناعي للآيفون",
             reply: "akeed, bkhalleha elyom w bakhabrak",
             ui: PhoneUI(manager: "المدير", online: "متصل", copied: "تم النسخ", message: "رسالة",
                         inSimpleWords: "بكلمات بسيطة", toEnglish: "إلى الإنجليزية", applied: "تم تطبيق إلى الإنجليزية",
                         undo: "تراجع", reply: "رد", simplify: "تبسيط", translate: "ترجمة",
                         friendly: "ودّي", space: "مسافة", returnKey: "رجوع")),
    ]

    /// Registry entries: "11" for English, "11-ja" and so on.
    static var all: [String: Episode] {
        Dictionary(uniqueKeysWithValues: languages.map { copy in
            (copy.code == "en" ? "11" : "11-\(copy.code)", make(copy))
        })
    }

    static let durations: [Double] = [2.8, 3.6, 4.2, 4.4, 3.2, 2.8, 4.6]
    static var starts: [Double] {
        durations.indices.map { index in durations.prefix(index).reduce(0, +) }
    }

    static func make(_ c: Copy) -> Episode {
        let suffix = c.code == "en" ? "" : "-\(c.code)"
        return Episode(name: "ep11-big-words-from-the-boss\(suffix)",
                       scenes: [hook(c), confused(c), simplify(c), typeReply(c), convert(c), send(c), end(c)])
    }

    static let phoneScale: CGFloat = 1.5
    static let phoneCenter = CGPoint(x: Canvas.safe.midX, y: 852)
    static let labelY: CGFloat = 238

    static func phone(_ state: PhoneState, enter: Double = 1) -> some View {
        PhoneMock(state: state)
            .scaleEffect(phoneScale)
            .position(phoneCenter)
            .offset(y: (1 - enter) * 1300)
    }

    static func label(_ c: Copy, _ text: String, t: Double, start: Double, end: Double? = nil, color: Color = Ink.text) -> some View {
        let out = end.map { 1 - progress(t, $0, 0.2) } ?? 1
        return PopLine(text: text, t: t, start: start, size: 60, color: color)
            .multilineTextAlignment(.center)
            .opacity(out)
            .frame(width: Canvas.safe.width, alignment: .center)
            .environment(\.layoutDirection, c.rtl ? .rightToLeft : .leftToRight)
            .position(x: Canvas.safe.midX, y: labelY)
    }

    static func base(_ c: Copy) -> PhoneState {
        var state = PhoneState()
        state.ui = c.ui
        state.incoming = jargon
        return state
    }

    /// The phone after Simplify: the plain-English version above the field.
    static func afterSimplify(_ c: Copy, field: String = "", english: Bool = false, pressed: String? = nil) -> PhoneState {
        var state = base(c)
        state.fieldText = field
        state.fieldIsEnglish = english
        state.pressedKey = pressed
        state.simplified = simple
        state.simplifiedProgress = 1
        return state
    }

    // MARK: 1 — Hook (2.8 s)

    static func hook(_ c: Copy) -> Scene {
        Scene(2.8) { t in
            ZStack {
                InkBackground(t: starts[0] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 24) {
                        Pill(text: "POV 😵")
                            .scaleEffect(max(0.001, backOut(progress(t, 0.05, 0.35))), anchor: .leading)
                        PopLine(text: c.hook[0], t: t, start: 0.3, size: c.hookSize)
                        PopLine(text: c.hook[1], t: t, start: 0.6, size: c.hookSize)
                        PopLine(text: c.hook[2], t: t, start: 1.0, size: c.hookBigSize, color: Ink.violetBright)
                    }
                }
                .environment(\.layoutDirection, c.rtl ? .rightToLeft : .leftToRight)
                .opacity(exitFade(t, sceneDuration: 2.8))
            }
        }
    }

    // MARK: 2 — The message (3.6 s)

    static func confused(_ c: Copy) -> Scene {
        Scene(3.6) { t in
            ZStack {
                InkBackground(t: starts[1] + t)
                phone(base(c), enter: easeOut(progress(t, 0, 0.5)))
                label(c, c.wait, t: t, start: 1.2)
            }
        }
    }

    // MARK: 3 — Copy it, tap Simplify (4.2 s)

    static func simplify(_ c: Copy) -> Scene {
        Scene(4.2) { t in
            let done = t >= 1.7
            var state = base(c)
            state.incomingCopied = true
            state.stripOffer = !done
            state.simplifyTap = progress(t, 1.0, 0.55)
            if done {
                state.simplified = simple
                state.simplifiedProgress = progress(t, 1.7, 0.4)
            }
            return ZStack {
                InkBackground(t: starts[2] + t)
                phone(state)
                label(c, c.copyTap, t: t, start: 0, end: 1.6)
                label(c, c.thatsAll, t: t, start: 2.0, color: Ink.violetBright)
            }
        }
    }

    // MARK: 4 — Reply in your language (4.4 s)

    static func typeReply(_ c: Copy) -> Scene {
        // Finish typing with ~0.5 s to spare, however long the reply is.
        let speed = max(14, Double(c.reply.count) / 3.3)
        return Scene(4.4) { t in
            let typedText = typed(c.reply, t, start: 0.6, speed: speed)
            let current = typedText.last.map { String($0).lowercased() }
            let typing = typedText.count < c.reply.count && t >= 0.6
            ZStack {
                InkBackground(t: starts[3] + t)
                phone(afterSimplify(c, field: typedText, pressed: typing ? current : nil))
                label(c, c.replyIn, t: t, start: 0.2)
            }
        }
    }

    // MARK: 5 — Tap ✦ To English (3.2 s)

    static func convert(_ c: Copy) -> Scene {
        Scene(3.2) { t in
            let converted = t >= 1.0
            var state = afterSimplify(c, field: converted ? english : c.reply, english: converted)
            state.stripConverted = converted
            state.toEnglishTap = progress(t, 0.4, 0.55)
            state.sparkle = progress(t, 1.0, 0.9)
            return ZStack {
                InkBackground(t: starts[4] + t)
                phone(state)
                label(c, c.tapToEnglish, t: t, start: 0, end: 0.95)
                label(c, c.perfect, t: t, start: 1.1, color: Ink.violetBright)
            }
        }
    }

    // MARK: 6 — Send (2.8 s)

    static func send(_ c: Copy) -> Scene {
        Scene(2.8) { t in
            let sent = t >= 0.55
            var state = afterSimplify(c, field: sent ? "" : english, english: !sent)
            state.sentText = sent ? english : nil
            state.sentProgress = progress(t, 0.55, 0.35)
            state.sendTap = progress(t, 0.2, 0.4)
            return ZStack {
                InkBackground(t: starts[5] + t)
                phone(state)
                Text(c.done)
                    .font(.system(size: 52, weight: .heavy))
                    .foregroundStyle(Ink.background)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 40)
                    .padding(.vertical, 20)
                    .background(Ink.green, in: Capsule())
                    .frame(maxWidth: Canvas.safe.width)
                    .scaleEffect(max(0.001, backOut(progress(t, 0.95, 0.35))))
                    .position(x: Canvas.safe.midX, y: labelY)
            }
            .opacity(exitFade(t, sceneDuration: 2.8))
        }
    }

    // MARK: 7 — End (4.6 s)

    static func end(_ c: Copy) -> Scene {
        Scene(4.6) { t in
            let brand = progress(t, 2.0, 0.5)
            ZStack {
                InkBackground(t: starts[6] + t)
                SafeLayer {
                    VStack(alignment: .leading, spacing: 18) {
                        PopLine(text: c.end[0], t: t, start: 0.15, size: c.endSize)
                        PopLine(text: c.end[1], t: t, start: 0.6, size: c.endSize, color: Ink.muted)
                        PopLine(text: c.end[2], t: t, start: 1.05, size: c.endSize, color: Ink.violetBright)
                        Spacer().frame(height: 90)
                        HStack(spacing: 24) {
                            BrandMark(size: 110)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Key Brain")
                                    .font(.system(size: 64, weight: .heavy))
                                    .fontWidth(.expanded)
                                    .foregroundStyle(Ink.text)
                                Text(c.tagline)
                                    .font(.system(size: 38, weight: .semibold))
                                    .foregroundStyle(Ink.muted)
                            }
                        }
                        .opacity(easeOut(brand))
                        .scaleEffect(0.9 + 0.1 * backOut(brand), anchor: .leading)
                    }
                }
                .environment(\.layoutDirection, c.rtl ? .rightToLeft : .leftToRight)
            }
        }
    }
}
