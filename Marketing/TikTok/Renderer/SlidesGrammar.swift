//
//  SlidesGrammar.swift
//  Key Brain — "Grammar test" quiz slideshow for the English account
//
//  Asks the viewer: which one is correct? Each question is followed by its
//  answer with a one-line rule, then a score slide that asks for comments,
//  then Key Brain. Comments ("I got 3/4") are what push a quiz.
//
//    1      hook: can you get all 4 right?
//    2–9    question, answer (×4)
//    10     how many did you get? comment your score
//    11     or let your keyboard catch them → Key Brain, coming soon
//
//  Calm drawn backgrounds (CalmScene), no people.
//
//  Use:  render slides grammar-en <folder>   (run from the project folder)
//

import SwiftUI

enum SlidesGrammar {
    struct Question {
        let options: [String]   // A, B
        let correct: Int
        let rule: String
        let scene: CalmScene.Style
    }

    static let questions = [
        Question(options: ["Me and Sam went to lunch.", "Sam and I went to lunch."], correct: 1,
                 rule: "Take Sam out: \"I went\", not \"me went\".", scene: .dawn),
        Question(options: ["There's less people here today.", "There are fewer people here today."], correct: 1,
                 rule: "Fewer for things you can count. Less for things you can't.", scene: .sea),
        Question(options: ["The rain will affect our plans.", "The rain will effect our plans."], correct: 0,
                 rule: "Affect is the action. Effect is the result.", scene: .meadow),
        Question(options: ["The team lost its best player.", "The team lost it's best player."], correct: 0,
                 rule: "It's = it is. \"The team lost it is best player\"? ❌", scene: .dusk),
    ]

    static func slides(for id: String) -> [AnyView]? {
        guard id == "grammar-en" else { return nil }
        var slides: [AnyView] = [AnyView(hook())]
        for (i, q) in questions.enumerated() {
            slides.append(AnyView(question(q, number: i + 1, answered: false)))
            slides.append(AnyView(question(q, number: i + 1, answered: true)))
        }
        slides.append(AnyView(score()))
        slides.append(AnyView(end()))
        return slides
    }

    private static let red = Color(hex: 0xFE2C55)
    private static let green = Color(hex: 0x22C55E)

    private static func top<V: View>(y: CGFloat, @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 22) { content() }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: y)
    }

    /// One answer row: "A  Me and Sam went to lunch."
    private static func option(_ letter: String, _ text: String, state: OptionState) -> some View {
        HStack(alignment: .top, spacing: 22) {
            Text(letter)
                .font(.system(size: 40, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 66, height: 66)
                .background(state == .right ? green : Color(hex: 0x1C1C1E), in: Circle())
            Text(text)
                .font(.system(size: 46, weight: .bold))
                .foregroundStyle(state == .wrong ? Color(hex: 0x8E8E93) : .black)
                .strikethrough(state == .wrong, color: red)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if state == .right {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 54, weight: .bold))
                    .foregroundStyle(green)
            }
        }
        .padding(.horizontal, 30).padding(.vertical, 26)
        .background(Color.white.opacity(state == .wrong ? 0.8 : 1), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
            .stroke(state == .right ? green : .clear, lineWidth: 6))
        .shadow(color: .black.opacity(0.2), radius: 12, y: 5)
    }

    private enum OptionState { case plain, right, wrong }

    // MARK: - Slides

    static func hook() -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .mist)
            top(y: 560) {
                SlidesQuiz.box("Grammar test 📝", size: 58, fill: Ink.violet, ink: .white)
                SlidesQuiz.box("Can you get all 4 right? 🤔", size: 74)
                SlidesQuiz.box("Comment your score at the end 👇", size: 46, fill: red, ink: .white)
            }
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func question(_ q: Question, number: Int, answered: Bool) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: q.scene)
            top(y: 640) {
                SlidesQuiz.box(answered ? "Answer: \(["A", "B"][q.correct]) ✅" : "\(number)/4 · Which one is correct? 🤔",
                               size: 54, fill: answered ? green : .white, ink: answered ? .white : .black)
                VStack(spacing: 20) {
                    ForEach(Array(q.options.enumerated()), id: \.offset) { i, text in
                        option(["A", "B"][i], text,
                               state: !answered ? .plain : (i == q.correct ? .right : .wrong))
                    }
                }
                .frame(width: 880)
                if answered {
                    SlidesQuiz.box("💡 " + q.rule, size: 42, fill: Color.black.opacity(0.75), ink: .white)
                } else {
                    SlidesQuiz.box("Answer on the next slide 👉", size: 42, fill: red, ink: .white)
                }
            }
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func score() -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .dawn)
            top(y: 640) {
                SlidesQuiz.box("How many did you get? 🧠", size: 66)
                Spacer().frame(height: 10)
                SlidesQuiz.box("4/4  Grammar boss 😎", size: 52)
                SlidesQuiz.box("3/4  So close 💪", size: 52)
                SlidesQuiz.box("0–2  Same here, honestly 😭", size: 52)
                Spacer().frame(height: 10)
                SlidesQuiz.box("Comment your score 👇", size: 56, fill: red, ink: .white)
            }
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func end() -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .night)
            top(y: 380) {
                SlidesQuiz.box("Or let your keyboard catch them for you ✨", size: 60)
                SlidesQuiz.box("Type → tap ✓ Fix Grammar → send", size: 46, fill: Ink.violet, ink: .white)
            }
            SlidesTalk.typedCard(label: "You type", typed: "me and sam went to lunch, there was less people then usual",
                                 result: "Sam and I went to lunch. There were fewer people than usual.",
                                 resultLabel: "Key Brain · Fix Grammar", good: true)
                .position(x: Canvas.safe.midX, y: 850)
            VStack(spacing: 22) {
                HStack(spacing: 20) {
                    BrandMark(size: 96)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Key Brain").font(.system(size: 54, weight: .heavy)).fontWidth(.expanded).foregroundStyle(.white)
                        Text("AI keyboard for iPhone").font(.system(size: 30, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                    }
                }
                .padding(.horizontal, 30).padding(.vertical, 18)
                .background(Color.black.opacity(0.55), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
                SlidesQuiz.box("Coming soon to iPhone 🔔 Follow for launch day", size: 46, fill: red, ink: .white)
            }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: 1330)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
