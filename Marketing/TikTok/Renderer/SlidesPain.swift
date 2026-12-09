//
//  SlidesPain.swift
//  Key Brain — TikTok photo slideshow "Working in your second language" (pain points)
//
//  Hits the real feeling first: the small, private, painful moments of
//  working in English when you think in another language. Each slide is a
//  "that's me" moment people send to friends. Then the turn ("you're not bad
//  at English") and only at the very end the app.
//
//  Use:  render slides pain-en <folder>   (also pain-ja, pain-es, pain-fr, pain-ar)
//

import SwiftUI

enum SlidesPain {
    struct Copy {
        let cover: [String]
        let drafts: String
        let questionMark: String
        let translate: String
        let typo: String
        let meeting: String
        let credit: String
        let turn: [String]
        let cta: [String]
        let notes: String
        let sent: String
        let translateSource: String      // what they type into a translator
        let badEnglish: String           // what the translator gives back
    }

    static let copy: [String: Copy] = [
        "en": Copy(cover: ["Nobody talks about how tiring it is", "to work in your second language 💔"],
                   drafts: "Rewriting a 2-line message 5 times before sending it",
                   questionMark: "Your boss replies \"?\" and you overthink it for an hour",
                   translate: "Copy → translate → paste back… and it still sounds weird",
                   typo: "Spotting the mistake 2 seconds after you hit send 😩",
                   meeting: "Knowing the answer in the meeting…\nand staying quiet because you can't say it fast enough in English",
                   credit: "Watching someone with \"better English\" get the credit for your idea 💔",
                   turn: ["You're not bad at English.", "You're doing your job in two languages at once. 💜"],
                   cta: ["What finally helped me 👇", "A keyboard that turns the way I think into perfect English"],
                   notes: "Notes", sent: "Sent",
                   translateSource: "hari, mama ada iwara karala kiyannam",
                   badEnglish: "Okay, me today finishing and telling."),
        "ja": Copy(cover: ["誰も言わないけど、", "第二言語で働くのって\n本当に疲れる 💔"],
                   drafts: "2行のメッセージを\n送る前に5回書き直す",
                   questionMark: "上司の返信が「?」だけで、\n1時間悩む",
                   translate: "コピー → 翻訳 → 貼り付け…\nそれでも何か変",
                   typo: "送信した2秒後にミスに気づく 😩",
                   meeting: "会議で答えは\nわかってるのに…\n英語ですぐ言えなくて\n黙ってしまう",
                   credit: "「英語がうまい人」が、\n自分のアイデアで\n評価される 💔",
                   turn: ["あなたは英語が\n苦手なんじゃない。", "2つの言語で同時に\n仕事をしているだけ 💜"],
                   cta: ["私を救ってくれたもの 👇", "考えたままの言葉を、\n完璧な英語にしてくれるキーボード"],
                   notes: "メモ", sent: "送信済み",
                   translateSource: "はい、今日終わらせて連絡します",
                   badEnglish: "Yes, today finish and contact."),
        "es": Copy(cover: ["Nadie habla de lo agotador que es", "trabajar en tu segundo idioma 💔"],
                   drafts: "Reescribir un mensaje de 2 líneas 5 veces antes de enviarlo",
                   questionMark: "Tu jefe responde \"?\" y le das vueltas una hora",
                   translate: "Copiar → traducir → pegar… y sigue sonando raro",
                   typo: "Ver el error 2 segundos después de enviarlo 😩",
                   meeting: "Saber la respuesta en la reunión…\ny quedarte callado porque no puedes decirlo rápido en inglés",
                   credit: "Ver a alguien con \"mejor inglés\" llevarse el mérito de tu idea 💔",
                   turn: ["No eres malo en inglés.", "Haces tu trabajo en dos idiomas a la vez. 💜"],
                   cta: ["Lo que por fin me ayudó 👇", "Un teclado que convierte lo que pienso en inglés perfecto"],
                   notes: "Notas", sent: "Enviado",
                   translateSource: "claro, lo termino hoy y le aviso",
                   badEnglish: "Clear, I finish it today and I warn him."),
        "fr": Copy(cover: ["Personne ne dit à quel point c'est épuisant", "de travailler dans une autre langue 💔"],
                   drafts: "Réécrire un message de 2 lignes 5 fois avant de l'envoyer",
                   questionMark: "Ton boss répond « ? » et tu stresses pendant une heure",
                   translate: "Copier → traduire → coller… et ça sonne toujours bizarre",
                   typo: "Voir la faute 2 secondes après avoir envoyé 😩",
                   meeting: "Connaître la réponse en réunion…\net te taire parce que tu ne peux pas le dire assez vite en anglais",
                   credit: "Voir quelqu'un avec un « meilleur anglais » récupérer le mérite de ton idée 💔",
                   turn: ["Tu n'es pas nul en anglais.", "Tu fais ton travail dans deux langues à la fois. 💜"],
                   cta: ["Ce qui m'a enfin aidé 👇", "Un clavier qui transforme ce que je pense en anglais parfait"],
                   notes: "Notes", sent: "Envoyé",
                   translateSource: "d'accord, je le finis aujourd'hui et je vous préviens",
                   badEnglish: "Agreed, I finish it today and I warn you."),
        "ar": Copy(cover: ["لا أحد يتحدث عن مدى التعب", "عندما تعمل بلغتك الثانية 💔"],
                   drafts: "تعيد كتابة رسالة من سطرين ٥ مرات قبل إرسالها",
                   questionMark: "مديرك يرد بـ \"?\" وتظل تفكر فيها ساعة",
                   translate: "نسخ ← ترجمة ← لصق… وما زالت تبدو غريبة",
                   typo: "تكتشف الخطأ بعد ثانيتين من الإرسال 😩",
                   meeting: "تعرف الإجابة في الاجتماع…\nوتبقى صامتًا لأنك لا تستطيع قولها بسرعة بالإنجليزية",
                   credit: "ترى شخصًا \"إنجليزيته أفضل\" يأخذ الفضل على فكرتك 💔",
                   turn: ["لست ضعيفًا في الإنجليزية.", "أنت تعمل بلغتين في نفس الوقت 💜"],
                   cta: ["ما ساعدني أخيرًا 👇", "لوحة مفاتيح تحوّل ما أفكر به إلى إنجليزية مثالية"],
                   notes: "ملاحظات", sent: "تم الإرسال",
                   translateSource: "أكيد، بخلّصها اليوم وبخبرك",
                   badEnglish: "Sure, with finish it the day and with tell you."),
    ]

    static func slides(for id: String) -> [AnyView]? {
        let parts = id.split(separator: "-")
        guard parts.count == 2, parts[0] == "pain",
              let c = copy[String(parts[1])],
              let lang = Episode11.languages.first(where: { $0.code == parts[1] }) else { return nil }
        return [
            AnyView(cover(c, lang)),
            AnyView(drafts(c, lang)),
            AnyView(questionMark(c, lang)),
            AnyView(translate(c, lang)),
            AnyView(typo(c, lang)),
            AnyView(statement(c.meeting, lang)),
            AnyView(statement(c.credit, lang)),
            AnyView(turn(c, lang)),
            AnyView(cta(c, lang)),
        ]
    }

    // MARK: - Pieces

    private static func direction(_ lang: Episode11.Copy) -> LayoutDirection {
        lang.rtl ? .rightToLeft : .leftToRight
    }

    /// A light phone screen, like a screenshot: status bar, a title, then `content`.
    static func screen<Content: View>(_ title: String, dim: Double = 0, @ViewBuilder content: () -> Content) -> some View {
        ZStack(alignment: .top) {
            Color(hex: 0xF2F1F6)
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("23:47").font(.system(size: 40, weight: .semibold))
                    Spacer()
                    HStack(spacing: 12) {
                        Image(systemName: "cellularbars")
                        Image(systemName: "wifi")
                        Image(systemName: "battery.25")
                    }
                    .font(.system(size: 34, weight: .semibold))
                }
                .foregroundStyle(.black)
                .padding(.horizontal, 70)
                .padding(.top, 50)
                .frame(height: 130)
                HStack(spacing: 18) {
                    Image(systemName: "chevron.left").font(.system(size: 44, weight: .semibold)).foregroundStyle(Color(hex: 0x007AFF))
                    Text(title).font(.system(size: 50, weight: .bold)).foregroundStyle(.black)
                    Spacer()
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 24)
                content()
                    .padding(.horizontal, 50)
                    .padding(.top, 30)
                Spacer(minLength: 0)
            }
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// The pain, in a TikTok-style box low on the screen.
    private static func caption(_ text: String, _ lang: Episode11.Copy, y: CGFloat = 1220, red: Bool = false) -> some View {
        SlidesQuiz.box(text, size: 54, fill: red ? Color(hex: 0xFE2C55) : .white, ink: red ? .white : .black)
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: y)
    }

    private static func dark(_ seed: Double) -> some View {
        ZStack {
            Color.black
            RadialGradient(colors: [Color(hex: 0x2A1E5C).opacity(0.8), .clear],
                           center: .init(x: 0.2 + 0.08 * seed, y: 0.2 + 0.03 * seed),
                           startRadius: 0, endRadius: 1300)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    private static func draftsList() -> some View {
        let drafts = ["Dear sir, I am having a doubt regarding…",
                      "Hello sir, kindly let me know that…",
                      "Hi, I wanted to ask that whether…",
                      "Hi, can I ask one small thing…"]
        return VStack(alignment: .leading, spacing: 26) {
            ForEach(drafts.indices, id: \.self) { index in
                Text(drafts[index])
                    .font(.system(size: 52))
                    .foregroundStyle(Color(hex: 0x8E8E93))
                    .strikethrough(true, color: Color(hex: 0xFF3B30))
            }
            Text("Hi! Quick question: …")
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(.black)
            Text("draft 5 😮‍💨")
                .font(.system(size: 34, weight: .medium))
                .foregroundStyle(Color(hex: 0x8E8E93))
        }
    }

    // MARK: - Slides

    static func cover(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            screen(c.notes, dim: 0.55) { draftsList() }
            VStack(spacing: 18) {
                SlidesQuiz.box(c.cover[0], size: 68)
                SlidesQuiz.box(c.cover[1], size: 68, fill: Color(hex: 0xFE2C55), ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 960)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func drafts(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            screen(c.notes) { draftsList() }
            caption(c.drafts, lang)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func questionMark(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            screen(lang.ui.manager) {
                VStack(alignment: .leading, spacing: 26) {
                    Text("Hi, I have done the needful. Kindly check and revert 🙏")
                        .font(.system(size: 52))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 36).padding(.vertical, 26)
                        .background(Color(hex: 0x007AFF), in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                        .frame(maxWidth: 800)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Text("?")
                        .font(.system(size: 80, weight: .medium))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 44).padding(.vertical, 20)
                        .background(Color(hex: 0xE5E5EA), in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                    Text("Read 23:47")
                        .font(.system(size: 30))
                        .foregroundStyle(Color(hex: 0x8E8E93))
                }
                .padding(.top, 200)
            }
            caption(c.questionMark, lang)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func translate(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            screen(lang.ui.translate) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(c.translateSource)
                        .font(.system(size: 56, weight: .medium))
                        .foregroundStyle(.black)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(40)
                        .frame(maxWidth: .infinity, alignment: lang.rtl ? .trailing : .leading)
                    Rectangle().fill(Color(hex: 0xE2E2E8)).frame(height: 2)
                    HStack(alignment: .top) {
                        Text(c.badEnglish)
                            .font(.system(size: 56, weight: .semibold))
                            .foregroundStyle(Color(hex: 0x1A56DB))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Text("🤨").font(.system(size: 70))
                    }
                    .padding(40)
                }
                .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
                .padding(.top, 60)
            }
            caption(c.translate, lang)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func typo(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            screen(c.sent) {
                VStack(alignment: .leading, spacing: 22) {
                    HStack(spacing: 14) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(Color(hex: 0x34C759))
                        Text("To: Manager").foregroundStyle(Color(hex: 0x8E8E93))
                    }
                    .font(.system(size: 38, weight: .medium))
                    (Text("Hi, I will send the final report ")
                     + Text("tommorow").underline(true, pattern: .dot, color: Color(hex: 0xFF3B30)).foregroundStyle(Color(hex: 0xFF3B30))
                     + Text(" morning. Thanks you!"))
                        .font(.system(size: 52, weight: .medium))
                        .foregroundStyle(.black)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(44)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
                .padding(.top, 60)
            }
            caption(c.typo, lang)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    /// A quiet, dark slide: just the feeling, in big white words.
    static func statement(_ text: String, _ lang: Episode11.Copy) -> some View {
        ZStack {
            dark(Double(text.count % 7))
            Text(text)
                .font(.system(size: 76, weight: .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.leading)
                .lineSpacing(8)
                .fixedSize(horizontal: false, vertical: true)
                .frame(width: Canvas.safe.width, alignment: .leading)
                .environment(\.layoutDirection, direction(lang))
                .position(x: Canvas.safe.midX, y: 820)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func turn(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack {
            dark(3)
            VStack(alignment: .leading, spacing: 40) {
                Text(c.turn[0]).font(.system(size: 92, weight: .heavy)).foregroundStyle(.white)
                Text(c.turn[1]).font(.system(size: 66, weight: .heavy)).foregroundStyle(Ink.violetBright)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: Canvas.safe.width, alignment: .leading)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 820)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func cta(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = "Can you send the report today?"
        state.fieldText = Episode11.english
        state.fieldIsEnglish = true
        state.stripConverted = true
        return ZStack(alignment: .topLeading) {
            dark(5)
            VStack(alignment: .leading, spacing: 14) {
                Text(c.cta[0]).font(.system(size: 58, weight: .heavy)).foregroundStyle(.white)
                Text(c.cta[1]).font(.system(size: 46, weight: .bold)).foregroundStyle(Ink.violetBright)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            .frame(width: Canvas.safe.width, alignment: .leading)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 330)
            PhoneMock(state: state)
                .scaleEffect(1.0)
                .environment(\.layoutDirection, .leftToRight)
                .position(x: Canvas.safe.midX, y: 900)
            HStack(spacing: 20) {
                BrandMark(size: 80)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Key Brain").font(.system(size: 44, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                    Text(lang.tagline).font(.system(size: 28, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                }
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 1370)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
