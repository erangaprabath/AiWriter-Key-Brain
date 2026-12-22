//
//  SlidesPhoto.swift
//  Key Brain — TikTok photo slideshow with real photos (6 slides)
//
//  Every slide is a calm drawn scene (no people), with a
//  painful question on top. The app comes in on slide 3, then each slide
//  after it answers one pain with one tool.
//
//    1  pain (hook, a photo matched to the market)   4  pain → ✦ To English
//    2  pain                                         5  pain → Simplify
//    3  Meet Key Brain                               6  pain → tones + coming soon
//
//  Photos: Marketing/TikTok/Slideshows/photos (Pexels, see SOURCE.md).
//  Run the renderer from the project folder so the photo paths resolve.
//
//  Use:  render slides photo-en <folder>   (also photo-ja, photo-es, photo-fr, photo-ar)
//

import SwiftUI
import AppKit

enum SlidesPhoto {
    struct Copy {
        let pain1: String
        let pain2: String
        let meet: [String]          // title, subtitle
        let pain4: [String]         // question, answer
        let pain5: [String]
        let pain6: [String]
        let tones: [String]
        let search: String          // last-slide call to action (the app isn't on the App Store yet)
        let coverPhoto: String
    }

    static let copy: [String: Copy] = [
        "en": Copy(pain1: "Do you rewrite every work message 5 times before sending it? 😩",
                   pain2: "Does your boss reply \"?\" and you panic for an hour?",
                   meet: ["Meet Key Brain 💜", "The AI keyboard that writes your English for you"],
                   pain4: ["Know what to say, but not in English?", "Type it in your language → tap ✦ To English"],
                   pain5: ["Your boss writes big words you don't get?", "Copy it → tap Simplify"],
                   pain6: ["Scared you'll sound rude?", "Pick a tone and it's fixed"],
                   tones: ["😊 Friendly", "👔 Formal", "💪 Confident"],
                   search: "Coming soon to iPhone 🔔 Follow for launch day",
                   coverPhoto: "13573552"),
        "ja": Copy(pain1: "仕事のメッセージ、\n送る前に5回書き直してない？😩",
                   pain2: "上司の返信が「?」だけで、\n1時間パニックになる？",
                   meet: ["Key Brain 💜", "あなたの代わりに英語を書く\nAIキーボード"],
                   pain4: ["言いたいことはあるのに、\n英語にできない？", "日本語やローマ字で入力 →\n✦「英語に」をタップ"],
                   pain5: ["上司の難しい英語が\nわからない？", "コピーして「やさしく」をタップ"],
                   pain6: ["失礼に聞こえないか不安？", "トーンを選ぶだけ"],
                   tones: ["😊 フレンドリー", "👔 フォーマル", "💪 自信"],
                   search: "iPhone版 近日公開 🔔 フォローしてね",
                   coverPhoto: "16446040"),
        "es": Copy(pain1: "¿Reescribes cada mensaje del trabajo 5 veces antes de enviarlo? 😩",
                   pain2: "¿Tu jefe responde \"?\" y entras en pánico una hora?",
                   meet: ["Conoce Key Brain 💜", "El teclado con IA que escribe tu inglés por ti"],
                   pain4: ["¿Sabes qué decir, pero no en inglés?", "Escríbelo en español → toca ✦ A inglés"],
                   pain5: ["¿Tu jefe usa palabras que no entiendes?", "Cópialo → toca Simplificar"],
                   pain6: ["¿Miedo a sonar maleducado?", "Elige un tono y listo"],
                   tones: ["😊 Amable", "👔 Formal", "💪 Seguro"],
                   search: "Muy pronto en iPhone 🔔 Síguenos para no perdértelo",
                   coverPhoto: "6383268"),
        "fr": Copy(pain1: "Tu réécris chaque message pro 5 fois avant de l'envoyer ? 😩",
                   pain2: "Ton boss répond « ? » et tu paniques pendant une heure ?",
                   meet: ["Voici Key Brain 💜", "Le clavier IA qui écrit ton anglais pour toi"],
                   pain4: ["Tu sais quoi dire, mais pas en anglais ?", "Écris-le en français → touche ✦ En anglais"],
                   pain5: ["Ton boss utilise des mots que tu ne comprends pas ?", "Copie-le → touche Simplifier"],
                   pain6: ["Peur de paraître impoli ?", "Choisis un ton, c'est réglé"],
                   tones: ["😊 Amical", "👔 Formel", "💪 Confiant"],
                   search: "Bientôt sur iPhone 🔔 Abonne-toi pour ne pas le rater",
                   coverPhoto: "4584406"),
        "ar": Copy(pain1: "هل تعيد كتابة كل رسالة عمل ٥ مرات قبل إرسالها؟ 😩",
                   pain2: "مديرك يرد بـ \"?\" وتقلق لمدة ساعة؟",
                   meet: ["تعرّف على Key Brain 💜", "لوحة المفاتيح الذكية التي تكتب الإنجليزية عنك"],
                   pain4: ["تعرف ماذا تقول، لكن ليس بالإنجليزية؟", "اكتبها بالعربي أو العربيزي ← اضغط ✦ إلى الإنجليزية"],
                   pain5: ["مديرك يستخدم كلمات لا تفهمها؟", "انسخها ← اضغط تبسيط"],
                   pain6: ["تخاف أن تبدو غير مهذب؟", "اختر نبرة وانتهى الأمر"],
                   tones: ["😊 ودّي", "👔 رسمي", "💪 واثق"],
                   search: "قريبًا على الآيفون 🔔 تابعنا حتى لا يفوتك",
                   coverPhoto: "34922716"),
    ]

    static func slides(for id: String) -> [AnyView]? {
        let parts = id.split(separator: "-")
        guard parts.count == 2, parts[0] == "photo",
              let c = copy[String(parts[1])],
              let lang = Episode11.languages.first(where: { $0.code == parts[1] }) else { return nil }
        return [
            AnyView(pain(c.pain1, photo: c.coverPhoto, lang)),
            AnyView(pain(c.pain2, photo: "8213139", lang)),
            AnyView(meet(c, lang)),
            AnyView(fix(c.pain4, photo: "3771127", phone: toEnglishPhone(lang), lang)),
            AnyView(fix(c.pain5, photo: "4584396", phone: simplifyPhone(lang), lang)),
            AnyView(tones(c, lang)),
        ]
    }

    // MARK: - Pieces

    private static func direction(_ lang: Episode11.Copy) -> LayoutDirection {
        lang.rtl ? .rightToLeft : .leftToRight
    }

    /// The slide's background. These used to be stock photos of people; they
    /// are now calm drawn scenes (CalmScene), picked per old photo id so each
    /// slide keeps its own look. `dim` darkens it a little, for slides with a phone.
    static func photo(_ id: String, dim: Double = 0) -> some View {
        ZStack {
            CalmScene(style: scene(for: id))
            Color.black.opacity(dim * 0.35)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    private static func scene(for id: String) -> CalmScene.Style {
        switch id {
        case "13573552", "7534380", "7476968":  return .dawn
        case "8213139", "7534378", "15917686":  return .sea
        case "3771127", "9383914", "6383268":   return .meadow
        case "4584396", "20819356":             return .mist
        case "3958809", "15304367":             return .night
        default:                                return .dusk   // covers and "meet" slides
        }
    }

    private static func question(_ text: String, size: CGFloat = 62) -> some View {
        SlidesQuiz.box(text, size: size)
    }

    private static func answer(_ text: String) -> some View {
        SlidesQuiz.box(text, size: 50, fill: Ink.violet, ink: .white)
    }

    private static func phoneView(_ state: PhoneState, scale: CGFloat, y: CGFloat) -> some View {
        PhoneMock(state: state)
            .scaleEffect(scale)
            .environment(\.layoutDirection, .leftToRight)   // an English keyboard, never mirrored
            .position(x: Canvas.safe.midX, y: y)
    }

    private static func toEnglishPhone(_ lang: Episode11.Copy) -> PhoneState {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = "Can you send the report today?"
        state.fieldText = Episode11.english
        state.fieldIsEnglish = true
        state.stripConverted = true
        return state
    }

    private static func simplifyPhone(_ lang: Episode11.Copy) -> PhoneState {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = Episode11.jargon
        state.incomingCopied = true
        state.simplified = Episode11.simple
        state.simplifiedProgress = 1
        return state
    }

    // MARK: - Slides

    /// A photo and one painful question. Nothing else.
    static func pain(_ text: String, photo id: String, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            photo(id)
            question(text, size: 66)
                .frame(width: Canvas.safe.width)
                .environment(\.layoutDirection, direction(lang))
                .position(x: Canvas.safe.midX, y: 380)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func meet(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        var state = PhoneState()
        state.ui = lang.ui
        state.fieldText = lang.reply
        return ZStack(alignment: .topLeading) {
            photo("7279119", dim: 0.35)
            VStack(spacing: 16) {
                HStack(spacing: 18) {
                    BrandMark(size: 76)
                    question(c.meet[0], size: 62)
                }
                answer(c.meet[1])
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 360)
            phoneView(state, scale: 0.74, y: 1310)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    /// A pain, then the tool that fixes it, on the phone.
    static func fix(_ lines: [String], photo id: String, phone: PhoneState, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            photo(id, dim: 0.3)
            VStack(spacing: 16) {
                question(lines[0], size: 58)
                answer(lines[1])
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 370)
            phoneView(phone, scale: 0.74, y: 1310)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func tones(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            photo("3958809", dim: 0.35)
            VStack(spacing: 16) {
                question(c.pain6[0], size: 62)
                answer(c.pain6[1])
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 340)
            VStack(spacing: 22) {
                ForEach(c.tones, id: \.self) { SlidesQuiz.box($0, size: 56) }
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 820)
            VStack(spacing: 22) {
                HStack(spacing: 20) {
                    BrandMark(size: 96)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Key Brain").font(.system(size: 54, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                        Text(lang.tagline).font(.system(size: 30, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
                    }
                }
                .padding(.horizontal, 30).padding(.vertical, 18)
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                SlidesQuiz.box(c.search, size: 46, fill: Color(hex: 0xFE2C55), ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 1230)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
