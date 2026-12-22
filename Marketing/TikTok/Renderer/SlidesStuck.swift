//
//  SlidesStuck.swift
//  Key Brain — TikTok photo slideshow "Texting her in English" (6 slides)
//
//  Only about texting the girl you like when the chat is in English. No boss
//  or work messages here: those live in the other slideshows. Real photos of
//  a guy at his phone, a painful question on each slide, the app on slide 3,
//  then the three dating tones.
//
//    1  she replies… all in perfect English (cover photo matched to the market)
//    2  typing, deleting, typing for 20 minutes… she's still online
//    3  Meet Key Brain
//    4  want to flirt, don't know how in English → 😏 Flirty
//    5  want to say something sweet, it sounds cringe → 🌹 Romantic
//    6  out of things to say → 💘 Pick-up Line + coming soon
//
//  flirt-en (rough English → polished, no Sinhala), flirt-ja, flirt-es, flirt-fr, flirt-ar.
//  Run the renderer from the project folder so the photos load.
//

import SwiftUI

enum SlidesStuck {
    struct Copy {
        let coverPhoto: String
        let pain1: String
        let pain2: String
        let flirt: [String]          // question, answer
        let flirtTyped: String
        let sweet: [String]
        let sweetTyped: String
        let lines: [String]          // question, answer
        let lineTyped: String
        let youType: String
        let sends: String            // "Key Brain sends"
        let tones: [String]          // Flirty, Romantic, Pick-up Line (with emoji)
    }

    static let her = "Hey! Sorry for the late reply 😊 How was your weekend?"
    static let herWaiting = "Hello?? 😅"
    static let flirtEnglish = "Pretty good, but talking to you is the best part of my weekend 😏"
    static let sweetEnglish = "I really love talking to you every day. You make my days better 🌹"
    static let lineEnglish = "Are you a keyboard? Because you're just my type 😏"

    static let copy: [String: Copy] = [
        // English account: no Sinhala; "type it your way" is rough English.
        "en": Copy(coverPhoto: "7476968",
                   pain1: "She finally replied… and it's all in perfect English. Now what? 😳",
                   pain2: "Typing… deleting… typing again for 20 minutes 😩 and she's still online 👀",
                   flirt: ["Want to flirt… but don't know how in English? 😅", "Type it your way → 😏 Flirty"],
                   flirtTyped: "weekend was ok but talk with you is more better 😅",
                   sweet: ["Want to say something sweet… but it sounds cringe? 🥲", "Type it your way → 🌹 Romantic"],
                   sweetTyped: "you are very nice person i like talk with you everyday",
                   lines: ["Out of things to say? 😶", "Tap 💘 Pick-up Line"],
                   lineTyped: "you are my type",
                   youType: "You type", sends: "Key Brain sends",
                   tones: ["😏 Flirty", "🌹 Romantic", "💘 Pick-up Line"]),
        "ja": Copy(coverPhoto: "6545331",
                   pain1: "やっと返信が来た…\nでも全部英語。どうする？😳",
                   pain2: "入力して…消して…また入力して20分 😩\n彼女はまだオンライン 👀",
                   flirt: ["英語で口説きたいけど、\nやり方がわからない？😅", "日本語で入力 → 😏「ちょっと甘く」"],
                   flirtTyped: "週末は良かったけど、君と話すのが一番楽しい",
                   sweet: ["甘いこと言いたいけど、\nなんか痛い感じになる？🥲", "日本語で入力 → 🌹「ロマンチック」"],
                   sweetTyped: "君と毎日話すのが本当に好き",
                   lines: ["話すことがなくなった？😶", "💘「口説き文句」をタップ"],
                   lineTyped: "君はタイプだよ",
                   youType: "あなたの入力", sends: "Key Brainが送信",
                   tones: ["😏 ちょっと甘く", "🌹 ロマンチック", "💘 口説き文句"]),
        "es": Copy(coverPhoto: "7476968",
                   pain1: "Por fin te respondió… y todo en inglés. ¿Y ahora? 😳",
                   pain2: "Escribir… borrar… escribir otra vez por 20 minutos 😩 y ella sigue en línea 👀",
                   flirt: ["¿Quieres coquetear… pero no sabes cómo en inglés? 😅", "Escríbelo en español → 😏 Coqueto"],
                   flirtTyped: "el finde bien, pero hablar contigo es lo mejor 😏",
                   sweet: ["¿Quieres decir algo bonito… pero suena raro? 🥲", "Escríbelo en español → 🌹 Romántico"],
                   sweetTyped: "me encanta hablar contigo todos los días",
                   lines: ["¿Te quedaste sin tema? 😶", "Toca 💘 Frase para ligar"],
                   lineTyped: "eres mi tipo",
                   youType: "Escribes", sends: "Key Brain envía",
                   tones: ["😏 Coqueto", "🌹 Romántico", "💘 Frase para ligar"]),
        "fr": Copy(coverPhoto: "20819356",
                   pain1: "Elle a enfin répondu… et tout est en anglais. Et maintenant ? 😳",
                   pain2: "Écrire… effacer… réécrire pendant 20 minutes 😩 et elle est toujours en ligne 👀",
                   flirt: ["Tu veux flirter… mais tu ne sais pas comment en anglais ? 😅", "Écris-le en français → 😏 Charmeur"],
                   flirtTyped: "le week-end était cool, mais te parler c'est le meilleur 😏",
                   sweet: ["Tu veux dire un truc mignon… mais ça sonne bizarre ? 🥲", "Écris-le en français → 🌹 Romantique"],
                   sweetTyped: "j'adore te parler tous les jours",
                   lines: ["Plus rien à dire ? 😶", "Touche 💘 Phrase de drague"],
                   lineTyped: "t'es mon genre",
                   youType: "Tu écris", sends: "Key Brain envoie",
                   tones: ["😏 Charmeur", "🌹 Romantique", "💘 Phrase de drague"]),
        "ar": Copy(coverPhoto: "15917686",
                   pain1: "أخيرًا ردّت… وكل الرسالة بالإنجليزية. والآن؟ 😳",
                   pain2: "تكتب… تمسح… تكتب من جديد لمدة ٢٠ دقيقة 😩 وهي ما زالت متصلة 👀",
                   flirt: ["تريد أن تغازل… لكن لا تعرف كيف بالإنجليزية؟ 😅", "اكتبها بالعربي ← 😏 مغازل"],
                   flirtTyped: "الويكند كان حلو، بس الكلام معك أحلى 😏",
                   sweet: ["تريد أن تقول كلامًا جميلًا… لكنه يبدو محرجًا؟ 🥲", "اكتبها بالعربي ← 🌹 رومانسي"],
                   sweetTyped: "أحب أتكلم معك كل يوم",
                   lines: ["ما عندك شيء تقوله؟ 😶", "اضغط 💘 عبارة غزل"],
                   lineTyped: "أنت من نوعي",
                   youType: "تكتب", sends: "Key Brain يرسل",
                   tones: ["😏 مغازل", "🌹 رومانسي", "💘 عبارة غزل"]),
    ]

    static func slides(for id: String) -> [AnyView]? {
        let parts = id.split(separator: "-")
        guard parts.count == 2, parts[0] == "flirt",
              let c = copy[String(parts[1])],
              let lang = Episode11.languages.first(where: { $0.code == parts[1] }),
              let photoCopy = SlidesPhoto.copy[String(parts[1])] else { return nil }
        return [
            AnyView(cover(c, lang)),
            AnyView(waiting(c, lang)),
            AnyView(meet(photoCopy, typed: c.flirtTyped, lang)),
            AnyView(fix(c.flirt, photo: "7534378", typed: c.flirtTyped, tone: c.tones[0], english: flirtEnglish, c, lang)),
            AnyView(fix(c.sweet, photo: "9383914", typed: c.sweetTyped, tone: c.tones[1], english: sweetEnglish, c, lang)),
            AnyView(end(c, photoCopy, lang)),
        ]
    }

    // MARK: - Pieces

    private static func direction(_ lang: Episode11.Copy) -> LayoutDirection {
        lang.rtl ? .rightToLeft : .leftToRight
    }

    private static func question(_ text: String, size: CGFloat = 60) -> some View {
        SlidesQuiz.box(text, size: size)
    }

    private static func answer(_ text: String) -> some View {
        SlidesQuiz.box(text, size: 48, fill: Ink.violet, ink: .white)
    }

    private static func top<V: View>(_ lang: Episode11.Copy, y: CGFloat = 340, @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 16) { content() }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: y)
    }

    /// Her message, like a cropped chat screenshot. `status` shows under her name.
    private static func chatSticker(text: String, status: String? = nil, width: CGFloat = 760) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Text("S")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 54, height: 54)
                    .background(Color(hex: 0xE070B8), in: Circle())
                VStack(alignment: .leading, spacing: 0) {
                    Text("Sophie").font(.system(size: 32, weight: .bold)).foregroundStyle(.black)
                    if let status {
                        Text(status).font(.system(size: 24, weight: .semibold)).foregroundStyle(Color(hex: 0x34C759))
                    }
                }
            }
            Text(text)
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28).padding(.vertical, 20)
                .background(Color(hex: 0xE9E9EE), in: RoundedRectangle(cornerRadius: 32, style: .continuous))
        }
        .padding(26)
        .frame(width: width, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// What you type in your language → what Key Brain sends in English.
    private static func typedToSent(typed: String, tone: String, english: String, _ c: Copy, _ lang: Episode11.Copy) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(c.youType)
                .font(.system(size: 30, weight: .bold)).foregroundStyle(Color(hex: 0x6E6E73))
                .frame(maxWidth: .infinity, alignment: lang.rtl ? .trailing : .leading)
            Text(typed)
                .font(.system(size: 40, weight: .medium)).foregroundStyle(Color(hex: 0x3C3C43))
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 26).padding(.vertical, 18)
                .background(Color(hex: 0xF0F0F4), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
                .frame(maxWidth: .infinity, alignment: lang.rtl ? .trailing : .leading)
            HStack(spacing: 12) {
                Text("↓").font(.system(size: 44, weight: .heavy)).foregroundStyle(Ink.violet)
                Text("\(c.sends) · \(tone)")
                    .font(.system(size: 30, weight: .bold)).foregroundStyle(Ink.violet)
            }
            Text(english)
                .font(.system(size: 42, weight: .semibold)).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 28).padding(.vertical, 20)
                .background(Ink.violet, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
                .environment(\.layoutDirection, .leftToRight)
        }
        .padding(28)
        .frame(width: 800, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.35), radius: 20, y: 8)
    }

    // MARK: - Slides

    static func cover(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo(c.coverPhoto)
            top(lang, y: 330) { question(c.pain1, size: 64) }
            chatSticker(text: her)
                .rotationEffect(.degrees(-2))
                .position(x: Canvas.safe.midX, y: 1240)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func waiting(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo("7534380", dim: 0.15)
            top(lang, y: 340) { question(c.pain2, size: 58) }
            chatSticker(text: herWaiting, status: "online", width: 560)
                .rotationEffect(.degrees(2.5))
                .position(x: Canvas.safe.midX + 60, y: 1250)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func meet(_ p: SlidesPhoto.Copy, typed: String, _ lang: Episode11.Copy) -> some View {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = her
        state.ui.manager = "Sophie"   // her chat
        // What you type to her, in your own words (rough English on the English account).
        state.fieldText = typed
        return ZStack(alignment: .topLeading) {
            SlidesPhoto.photo("15304367", dim: 0.3)
            top(lang, y: 360) {
                HStack(spacing: 18) {
                    BrandMark(size: 76)
                    question(p.meet[0], size: 62)
                }
                answer(p.meet[1])
            }
            PhoneMock(state: state)
                .scaleEffect(0.74)
                .environment(\.layoutDirection, .leftToRight)
                .position(x: Canvas.safe.midX, y: 1310)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func fix(_ lines: [String], photo id: String, typed: String, tone: String, english: String,
                    _ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo(id, dim: 0.25)
            top(lang, y: 340) {
                question(lines[0], size: 56)
                answer(lines[1])
            }
            typedToSent(typed: typed, tone: tone, english: english, c, lang)
                .position(x: Canvas.safe.midX, y: 1160)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    /// Out of things to say → a pick-up line, then where to get the app.
    static func end(_ c: Copy, _ p: SlidesPhoto.Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            SlidesPhoto.photo(c.coverPhoto, dim: 0.5)
            top(lang, y: 320) {
                question(c.lines[0], size: 60)
                answer(c.lines[1])
            }
            typedToSent(typed: c.lineTyped, tone: c.tones[2], english: lineEnglish, c, lang)
                .position(x: Canvas.safe.midX, y: 800)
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
                SlidesQuiz.box(p.search, size: 46, fill: Color(hex: 0xFE2C55), ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .environment(\.layoutDirection, direction(lang))
            .position(x: Canvas.safe.midX, y: 1250)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
