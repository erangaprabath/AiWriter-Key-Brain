//
//  SlidesQuiz.swift
//  Key Brain — TikTok photo slideshow "Guess what your boss means" (quiz)
//
//  Made to look like a normal person's post, not an ad: a phone chat
//  screenshot as the background and TikTok-style white text boxes. No logo
//  until the last slide.
//
//  Flow (11 slides): hook (11 PM message) → 4 × (question, answer) → score
//  ("comment your score") → Simplify does it for you + Key Brain.
//
//  Use:  render slides quiz-en <folder>   (also quiz-ja, quiz-es, quiz-fr, quiz-ar)
//

import SwiftUI

enum SlidesQuiz {
    struct Question {
        let english: String
        let correct: Int                      // 0 = A
        let options: [String: [String]]       // language code → A, B, C
    }

    struct Copy {
        let hook: [String]
        let question: String
        let answer: String                    // "Answer: %@ ✅"
        let scoreTitle: String
        let scores: [String]                  // 4/4, 2–3, 0–1
        let commentAsk: String
        let cta: String
    }

    static let questions: [Question] = [
        Question(english: "Kindly revert at the earliest.", correct: 1, options: [
            "en": ["Go back to the start", "Reply to me soon", "Undo your code changes 💻"],
            "ja": ["最初に戻って", "早めに返信して", "コードの変更を元に戻して 💻"],
            "es": ["Vuelve al principio", "Respóndeme pronto", "Deshaz tus cambios de código 💻"],
            "fr": ["Reviens au début", "Réponds-moi vite", "Annule tes changements de code 💻"],
            "ar": ["ارجع إلى البداية", "رد عليّ بسرعة", "تراجع عن تغييرات الكود 💻"]]),
        Question(english: "Per my last email…", correct: 0, options: [
            "en": ["As I said already (you didn't read it 😬)", "This is my final email", "I'm emailing you one last time"],
            "ja": ["前にも言ったよね（読んでないでしょ 😬）", "これが最後のメールです", "最後にもう一度だけ送ります"],
            "es": ["Como ya dije (no lo leíste 😬)", "Este es mi último correo", "Te escribo por última vez"],
            "fr": ["Comme je l'ai déjà dit (tu ne l'as pas lu 😬)", "C'est mon dernier mail", "Je t'écris une dernière fois"],
            "ar": ["كما قلت سابقًا (لم تقرأها 😬)", "هذه آخر رسالة مني", "أراسلك للمرة الأخيرة"]]),
        Question(english: "Let's circle back on this.", correct: 1, options: [
            "en": ["Let's walk in a circle 🚶", "Let's talk later (maybe never)", "Let's go back to the office"],
            "ja": ["ぐるっと一周歩こう 🚶", "後で話そう（たぶん話さない）", "オフィスに戻ろう"],
            "es": ["Caminemos en círculo 🚶", "Lo hablamos luego (o nunca)", "Volvamos a la oficina"],
            "fr": ["Marchons en rond 🚶", "On en reparle plus tard (ou jamais)", "Retournons au bureau"],
            "ar": ["لنمشِ في دائرة 🚶", "نتحدث لاحقًا (أو أبدًا)", "لنعد إلى المكتب"]]),
        Question(english: "Let's take this offline.", correct: 2, options: [
            "en": ["Turn off your Wi-Fi 📴", "Meet in person, no phones", "Not here, let's talk in private"],
            "ja": ["Wi-Fiを切って 📴", "スマホなしで直接会おう", "ここじゃなく、個別に話そう"],
            "es": ["Apaga tu Wi-Fi 📴", "Veámonos sin móviles", "Aquí no, hablemos en privado"],
            "fr": ["Coupe ton Wi-Fi 📴", "Voyons-nous sans téléphone", "Pas ici, parlons en privé"],
            "ar": ["أطفئ الواي فاي 📴", "لنلتقِ بدون هواتف", "ليس هنا، لنتحدث على انفراد"]]),
    ]

    static let copy: [String: Copy] = [
        "en": Copy(hook: ["POV: your boss texts you at 11 PM 😭", "and you need Google to understand it", "Can you guess what it means? 👉"],
                   question: "What does it mean? 🤔", answer: "Answer: %@ ✅",
                   scoreTitle: "How many did you get? 🧠",
                   scores: ["4/4  Office legend 😎", "2–3  Getting there 💪", "0–1  Same here 😭"],
                   commentAsk: "Comment your score 👇", cta: "Or just copy it and tap Simplify ✨"),
        "ja": Copy(hook: ["POV: 夜11時に上司からメッセージ 😭", "翻訳しないと意味がわからない", "意味、わかる？👉"],
                   question: "どういう意味？🤔", answer: "正解は %@ ✅",
                   scoreTitle: "何問わかった？🧠",
                   scores: ["4/4  ビジネス英語マスター 😎", "2–3  あと少し 💪", "0–1  わかる、私も 😭"],
                   commentAsk: "スコアをコメントしてね 👇", cta: "それか、コピーして「やさしく」をタップ ✨"),
        "es": Copy(hook: ["POV: tu jefe te escribe a las 11 PM 😭", "y necesitas Google para entenderlo", "¿Adivinas qué significa? 👉"],
                   question: "¿Qué significa? 🤔", answer: "Respuesta: %@ ✅",
                   scoreTitle: "¿Cuántas acertaste? 🧠",
                   scores: ["4/4  Leyenda de oficina 😎", "2–3  Vas bien 💪", "0–1  Yo también 😭"],
                   commentAsk: "Comenta tu puntuación 👇", cta: "O cópialo y toca Simplificar ✨"),
        "fr": Copy(hook: ["POV : ton boss t'écrit à 23 h 😭", "et il te faut Google pour comprendre", "Tu devines ce que ça veut dire ? 👉"],
                   question: "Ça veut dire quoi ? 🤔", answer: "Réponse : %@ ✅",
                   scoreTitle: "Combien tu en as eu ? 🧠",
                   scores: ["4/4  Légende du bureau 😎", "2–3  Pas mal 💪", "0–1  Pareil 😭"],
                   commentAsk: "Dis ton score en commentaire 👇", cta: "Ou copie-le et touche Simplifier ✨"),
        "ar": Copy(hook: ["POV: مديرك يراسلك الساعة ١١ ليلًا 😭", "وتحتاج جوجل لتفهم رسالته", "هل تعرف المعنى؟ 👉"],
                   question: "ماذا تعني؟ 🤔", answer: "الإجابة: %@ ✅",
                   scoreTitle: "كم إجابة صحيحة؟ 🧠",
                   scores: ["4/4  أسطورة المكتب 😎", "2–3  قريب 💪", "0–1  وأنا كذلك 😭"],
                   commentAsk: "اكتب نتيجتك في التعليقات 👇", cta: "أو انسخها واضغط تبسيط ✨"),
    ]

    static let letters = ["A", "B", "C"]

    static func slides(for id: String) -> [AnyView]? {
        let parts = id.split(separator: "-")
        guard parts.count == 2, parts[0] == "quiz",
              let c = copy[String(parts[1])],
              let lang = Episode11.languages.first(where: { $0.code == parts[1] }) else { return nil }
        var views: [AnyView] = [AnyView(hook(c, lang))]
        for (index, q) in questions.enumerated() {
            views.append(AnyView(questionSlide(q, number: index + 1, reveal: false, c, lang)))
            views.append(AnyView(questionSlide(q, number: index + 1, reveal: true, c, lang)))
        }
        views.append(AnyView(score(c, lang)))
        views.append(AnyView(cta(c, lang)))
        return views
    }

    // MARK: - Native-looking pieces

    /// A TikTok-style text box: bold black words on a white rounded box.
    static func box(_ text: String, size: CGFloat = 50, fill: Color = .white, ink: Color = .black) -> some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(ink)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 26)
            .padding(.vertical, 14)
            .background(fill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
    }

    /// A full-screen phone chat, like a screenshot. `bubble` is the boss's latest message.
    static func chatScreen(_ ui: PhoneUI, bubble: String?, dim: Double) -> some View {
        ZStack(alignment: .top) {
            Color(hex: 0xF2F1F6)
            VStack(spacing: 0) {
                // Status bar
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
                // Header
                HStack(spacing: 22) {
                    Image(systemName: "chevron.left").font(.system(size: 44, weight: .semibold)).foregroundStyle(Color(hex: 0x007AFF))
                    Text(String(ui.manager.prefix(1)).uppercased())
                        .font(.system(size: 40, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 96, height: 96)
                        .background(Color(hex: 0x8E8E93), in: Circle())
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ui.manager).font(.system(size: 42, weight: .bold)).foregroundStyle(.black)
                        Text(ui.online).font(.system(size: 30)).foregroundStyle(Color(hex: 0x8E8E93))
                    }
                    Spacer()
                    Image(systemName: "phone").font(.system(size: 42)).foregroundStyle(Color(hex: 0x007AFF))
                }
                .padding(.horizontal, 40)
                .padding(.vertical, 22)
                .background(Color.white.opacity(0.9))
                Spacer()
                // Input bar
                HStack {
                    Text(ui.message).font(.system(size: 38)).foregroundStyle(Color(hex: 0xA0A0A8))
                    Spacer()
                }
                .padding(.horizontal, 36)
                .frame(height: 100)
                .background(Color.white, in: Capsule())
                .padding(.horizontal, 40)
                .padding(.bottom, 70)
            }
            if let bubble {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Sent the report 👍")
                        .font(.system(size: 44))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 36).padding(.vertical, 24)
                        .background(Color(hex: 0x007AFF), in: RoundedRectangle(cornerRadius: 40, style: .continuous))
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Text(bubble)
                        .font(.system(size: 54, weight: .medium))
                        .foregroundStyle(.black)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 40).padding(.vertical, 30)
                        .background(Color(hex: 0xE5E5EA), in: RoundedRectangle(cornerRadius: 44, style: .continuous))
                        .frame(maxWidth: 820, alignment: .leading)
                }
                .padding(.horizontal, 50)
                .padding(.top, 420)
            }
            Color.black.opacity(dim)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, .leftToRight)
    }

    private static func direction(_ lang: Episode11.Copy) -> LayoutDirection {
        lang.rtl ? .rightToLeft : .leftToRight
    }

    // MARK: - Slides

    static func hook(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            chatScreen(lang.ui, bubble: "Per my last email, kindly revert at the earliest and let's circle back offline.", dim: 0)
            VStack(spacing: 18) {
                box(c.hook[0], size: 60)
                box(c.hook[1], size: 46)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 960)
            box(c.hook[2], size: 54, fill: Color(hex: 0xFE2C55), ink: .white)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 1250)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, direction(lang))
    }

    static func questionSlide(_ q: Question, number: Int, reveal: Bool, _ c: Copy, _ lang: Episode11.Copy) -> some View {
        let options = q.options[lang.code] ?? q.options["en"]!
        let top = reveal ? String(format: c.answer, letters[q.correct]) : "\(number)/\(questions.count) · \(c.question)"
        return ZStack(alignment: .topLeading) {
            chatScreen(lang.ui, bubble: q.english, dim: 0.12)
            box(top, size: 52, fill: reveal ? Color(hex: 0x22C55E) : .white, ink: reveal ? .white : .black)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 790)
            VStack(alignment: .leading, spacing: 22) {
                ForEach(options.indices, id: \.self) { index in
                    option(letters[index], options[index],
                           state: !reveal ? .plain : (index == q.correct ? .right : .wrong))
                }
            }
            .frame(width: Canvas.safe.width, alignment: .leading)
            .position(x: Canvas.safe.midX, y: 1110)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, direction(lang))
    }

    enum OptionState { case plain, right, wrong }

    private static func option(_ letter: String, _ text: String, state: OptionState) -> some View {
        HStack(spacing: 22) {
            Text(letter)
                .font(.system(size: 44, weight: .heavy))
                .foregroundStyle(state == .right ? Color(hex: 0x22C55E) : .white)
                .frame(width: 76, height: 76)
                .background(state == .right ? Color.white : Color.black, in: Circle())
            Text(text)
                .font(.system(size: 44, weight: .bold))
                .foregroundStyle(state == .right ? .white : .black)
                .strikethrough(state == .wrong, color: .black.opacity(0.6))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if state == .right { Text("✅").font(.system(size: 46)) }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 18)
        .frame(maxWidth: .infinity)
        .background(state == .right ? Color(hex: 0x22C55E) : Color.white, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .opacity(state == .wrong ? 0.55 : 1)
        .shadow(color: .black.opacity(0.25), radius: 10, y: 4)
    }

    static func score(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        ZStack(alignment: .topLeading) {
            chatScreen(lang.ui, bubble: nil, dim: 0.6)
            VStack(spacing: 30) {
                box(c.scoreTitle, size: 66)
                Spacer().frame(height: 20)
                ForEach(c.scores, id: \.self) { box($0, size: 50) }
                Spacer().frame(height: 30)
                box(c.commentAsk, size: 54, fill: Color(hex: 0xFE2C55), ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 760)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, direction(lang))
    }

    static func cta(_ c: Copy, _ lang: Episode11.Copy) -> some View {
        var state = PhoneState()
        state.ui = lang.ui
        state.incoming = Episode11.jargon
        state.incomingCopied = true
        state.simplified = Episode11.simple
        state.simplifiedProgress = 1
        return ZStack(alignment: .topLeading) {
            chatScreen(lang.ui, bubble: nil, dim: 0.6)
            box(c.cta, size: 56)
                .frame(width: Canvas.safe.width)
                .position(x: Canvas.safe.midX, y: 290)
            PhoneMock(state: state)
                .scaleEffect(1.05)
                .environment(\.layoutDirection, .leftToRight)   // an English keyboard, never mirrored
                .position(x: Canvas.safe.midX, y: 860)
            HStack(spacing: 20) {
                BrandMark(size: 80)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Key Brain").font(.system(size: 44, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                    Text(lang.tagline).font(.system(size: 28, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                }
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1340)
        }
        .frame(width: Canvas.width, height: Canvas.height)
        .environment(\.layoutDirection, direction(lang))
    }
}
