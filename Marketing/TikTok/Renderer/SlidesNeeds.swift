//
//  SlidesNeeds.swift
//  Key Brain — 10 "do you need this?" slideshows for the English account
//
//  Each one asks the viewer about a real everyday need, makes it relatable,
//  then shows the Key Brain tool that answers it with two examples.
//
//    1  hook: a question + the message that causes it (a chat sticker)
//    2  Sound familiar? 3 relatable lines
//    3  tool + example 1
//    4  tool + example 2 (another part of life)
//    5  one line + Key Brain + coming soon
//
//  Tools and tones are the app's real ones (RefineMode, Reply). The rewrites
//  are written examples: run each through the app before posting.
//  Calm drawn backgrounds (CalmScene), no people.
//
//  Use:  render slides need-<id> <folder>   e.g. need-reply   (ids below)
//

import SwiftUI

enum SlidesNeeds {
    struct Sticker {
        let from: String?      // nil = your own message (blue)
        let text: String
    }

    struct Example {
        let tag: String        // "Copy it → tap Reply"
        let label: String      // "They sent" / "You type"
        let typed: String
        let tool: String       // shown as "Key Brain · <tool>"
        let result: String
    }

    struct Topic {
        let id: String
        let folder: String
        let hook: String
        let sticker: Sticker
        let familiar: [String]
        let examples: [Example]
        let end: String
        let tools: String
        let caption: String
    }

    static let topics: [Topic] = [
        Topic(id: "reply", folder: "01 Froze and Left Them on Read - Reply",
              hook: "Ever left a text on read… because you froze? 🫣",
              sticker: Sticker(from: "Jess", text: "Are you coming to my birthday on Saturday? 🎉"),
              familiar: ["Typing… deleting… typing again ⌨️", "3 hours later: \"haha yeah\" 💀", "Now it's awkward 🙈"],
              examples: [
                Example(tag: "Copy their message → tap Reply", label: "They sent",
                        typed: "Are you coming to my birthday on Saturday? 🎉", tool: "Reply",
                        result: "I'd love to! What time should I get there? 🎉"),
                Example(tag: "Works for work too 💼", label: "They sent",
                        typed: "Can you cover Sam's shift tomorrow?", tool: "Reply",
                        result: "Sorry, I can't cover tomorrow."),
              ],
              end: "Never get stuck on a reply again 💬", tools: "Reply, right in your keyboard",
              caption: "What's the longest you've left someone on read? 👀 #texting #overthinking #socialanxiety #relatable"),

        Topic(id: "summarize", folder: "02 Wrote an Essay - Summarize",
              hook: "They asked one question. You wrote an essay 😅",
              sticker: Sticker(from: nil, text: "So basically what happened was, first I went to… (4 more paragraphs)"),
              familiar: ["Nobody reads past line 2 😴", "Your point gets lost 🫥", "\"tl;dr?\" 💀"],
              examples: [
                Example(tag: "Tap ✂️ Summarize", label: "You type",
                        typed: "So I talked to the landlord and he said the plumber can't come until next week because he's busy, so the sink will stay broken until then, which is annoying.",
                        tool: "Summarize", result: "The plumber can't come until next week, so the sink stays broken until then."),
                Example(tag: "Long notes → the key point", label: "You type",
                        typed: "In the meeting we went over the budget again and after a lot of back and forth everyone agreed to move the launch to March.",
                        tool: "Summarize", result: "We agreed to move the launch to March."),
              ],
              end: "Say it in one line, not ten ✂️", tools: "Summarize, right in your keyboard",
              caption: "Be honest: are you a one-liner or a paragraph texter? 👇 #texting #worklife #relatable #emailtips"),

        Topic(id: "simplify", folder: "03 Email You Read 3 Times - Simplify",
              hook: "Read that email 3 times and still don't get it? 😵‍💫",
              sticker: Sticker(from: "Manager", text: "Per our discussion, please action the deliverables and circle back EOD."),
              familiar: ["Googling every second word 🔍", "Too scared to ask what it means 😬", "Guessing… and getting it wrong 🙃"],
              examples: [
                Example(tag: "Copy it → tap Simplify", label: "They sent",
                        typed: "Per our discussion, please action the deliverables and circle back EOD.", tool: "Simplify",
                        result: "Do the tasks we talked about and update me by the end of today."),
                Example(tag: "Even the scary letters 📄", label: "They sent",
                        typed: "The tenant shall remit payment no later than the first day of each calendar month.", tool: "Simplify",
                        result: "Pay your rent by the 1st of every month."),
              ],
              end: "Understand any message in one tap 💡", tools: "Simplify, right in your keyboard",
              caption: "What's the most confusing email you've ever got? 👇 #corporatespeak #worklife #officehumor #email"),

        Topic(id: "say-no", folder: "04 Say No Without Being Rude - Friendly",
              hook: "Need to say no without sounding rude? 😬",
              sticker: Sticker(from: "Alex", text: "Can you help me move this weekend? 📦"),
              familiar: ["Saying yes when you mean no 😩", "\"No\" sounds too harsh 😶", "Writing a novel of excuses 📜"],
              examples: [
                Example(tag: "Tap 😊 Friendly", label: "You type", typed: "no i can't help you move this weekend",
                        tool: "Friendly", result: "Sorry, I can't help you move this weekend! 😊"),
                Example(tag: "At work: tap 🌤 Positive", label: "You type", typed: "no I don't have time for this project",
                        tool: "Positive", result: "I'd love to help, but I don't have time for this project right now."),
              ],
              end: "Say no and stay friends 🤝", tools: "Friendly · Positive, right in your keyboard",
              caption: "Why is saying no SO hard? 😩 Tag someone who needs this 👇 #peoplepleaser #boundaries #relatable"),

        Topic(id: "confident", folder: "05 Sorry to Bother You - Confident",
              hook: "Do you start every email with \"Sorry to bother you\"? 🙃",
              sticker: Sticker(from: nil, text: "Sorry to bother you, I was just wondering if maybe…"),
              familiar: ["\"Just\", \"maybe\", \"sorry\" in every line 😅", "Sounding unsure when you're not 🫠", "Your good idea gets ignored 😑"],
              examples: [
                Example(tag: "Tap 💪 Confident", label: "You type",
                        typed: "Sorry to bother you, I was just wondering if I could maybe talk about a raise?",
                        tool: "Confident", result: "I'd like to talk about a raise."),
                Example(tag: "Pitch it like you mean it", label: "You type",
                        typed: "i think maybe my idea could work but i'm not sure",
                        tool: "Confident", result: "I think this idea could work."),
              ],
              end: "Sound as sure as you are 💪", tools: "Confident, right in your keyboard",
              caption: "How many times a day do you say \"sorry\" at work? 🙃 #worklife #confidence #careertips #emailtips"),

        Topic(id: "translate", folder: "06 Texting in Another Language - Translate",
              hook: "Texting someone who doesn't speak English? 🌍",
              sticker: Sticker(from: "Carlos (host)", text: "¿Llegas a las 8 o más tarde?"),
              familiar: ["Copy, switch apps, paste, copy back 🔁", "Hoping the translation isn't weird 🤞", "Doing it again for every message 😮‍💨"],
              examples: [
                Example(tag: "Copy it → tap Translate", label: "They sent", typed: "¿Llegas a las 8 o más tarde?",
                        tool: "Translate", result: "Are you arriving at 8 or later?"),
                Example(tag: "Reply in their language", label: "You type", typed: "Around 9, sorry! Traffic is bad",
                        tool: "Translate", result: "¡Sobre las 9, perdón! Hay mucho tráfico"),
              ],
              end: "Text anyone, in any language 🌍", tools: "Translate, right in your keyboard",
              caption: "Travelling soon? Save this ✈️ #travel #traveltips #language #iphonetips"),

        Topic(id: "k", folder: "07 Short Replies Sound Rude - Friendly",
              hook: "Do your quick replies come across as rude? 😶",
              sticker: Sticker(from: nil, text: "ok send it"),
              familiar: ["Short ≠ rude… but it reads rude 😬", "\"Are you okay??\" 🥲", "You were just busy! 🏃"],
              examples: [
                Example(tag: "Tap 😊 Friendly", label: "You type", typed: "ok send it",
                        tool: "Friendly", result: "Okay, please send it over! 😊"),
                Example(tag: "Tap ➕ Make Longer", label: "You type", typed: "thanks for fixing it",
                        tool: "Make Longer", result: "Thank you so much for fixing it. I really appreciate your help!"),
              ],
              end: "Short on time, not on manners 😊", tools: "Friendly · Make Longer, right in your keyboard",
              caption: "Is \"ok\" rude or just busy? Settle this 👇 #texting #textingetiquette #relatable #debate"),

        Topic(id: "improve", folder: "08 Rewriting One Message 5 Times - Improve",
              hook: "Do you rewrite one message 5 times before sending? 😩",
              sticker: Sticker(from: nil, text: "hey just checking if u saw my last email about the invoice"),
              familiar: ["Draft 1… draft 2… draft 5 📝", "Still not sure it sounds right 🤷", "20 minutes for 2 lines ⏳"],
              examples: [
                Example(tag: "Tap ✨ Improve", label: "You type",
                        typed: "hey just checking if u saw my last email about the invoice",
                        tool: "Improve", result: "Hi! Just following up on my last email about the invoice. Did you get a chance to look at it?"),
                Example(tag: "Job applications too 📄", label: "You type",
                        typed: "i am good at working with people and i work hard",
                        tool: "Improve", result: "I work well with people and I'm a hard worker."),
              ],
              end: "Write it once. Send it with confidence ✨", tools: "Improve, right in your keyboard",
              caption: "How many drafts before you hit send? 👇 #overthinking #worklife #emailtips #relatable"),

        Topic(id: "write", folder: "09 Blank Screen for a Hard Message - Write",
              hook: "Staring at a blank screen for a hard message? 😔",
              sticker: Sticker(from: nil, text: "I'm sorry I… (deleted)"),
              familiar: ["You know what you feel, not what to say 💭", "Scared it'll come out wrong 😟", "So you don't send anything 🫥"],
              examples: [
                Example(tag: "Say what you need → tap ✍️ Write", label: "You type",
                        typed: "say sorry to my friend for missing her birthday",
                        tool: "Write", result: "I'm so sorry I missed your birthday. I feel awful about it, and I hope you had a lovely day 💛"),
                Example(tag: "The awkward admin ones too", label: "You type",
                        typed: "ask my landlord to fix the heating",
                        tool: "Write", result: "Hi, the heating isn't working. Could you please arrange a repair as soon as possible? Thank you!"),
              ],
              end: "Find the words when you can't 💛", tools: "Write, right in your keyboard",
              caption: "What's the hardest text you've ever had to send? 💛 #mentalhealth #friendship #texting #relatable"),

        Topic(id: "flirt", folder: "10 Overthinking Texts to Your Crush - Flirty",
              hook: "Overthinking every text to your crush? 🫠",
              sticker: Sticker(from: "Sam", text: "Had fun today 😊"),
              familiar: ["Too much? Too little? 🤔", "Screenshot to the group chat for help 📸", "Reply 40 minutes later to seem chill 😎"],
              examples: [
                Example(tag: "Tap 😏 Flirty", label: "You type", typed: "had fun today too",
                        tool: "Flirty", result: "I had way too much fun today too 😏"),
                Example(tag: "Feeling bold? 💘 Pick-up Line", label: "You type", typed: "you are my type",
                        tool: "Pick-up Line", result: "Are you a keyboard? Because you're just my type 😉"),
              ],
              end: "Text your crush without the panic 💘", tools: "Flirty · Romantic · Pick-up Line, right in your keyboard",
              caption: "Rate this pick-up line out of 10 😏👇 #crush #texting #dating #pickuplines"),
    ]

    static func slides(for id: String) -> [AnyView]? {
        guard id.hasPrefix("need-"), let t = topics.first(where: { "need-\($0.id)" == id }),
              let index = topics.firstIndex(where: { $0.id == t.id }) else { return nil }
        let scenes: [CalmScene.Style] = [.dawn, .sea, .meadow, .mist, .dusk]
        func scene(_ n: Int) -> CalmScene.Style { scenes[(index + n) % scenes.count] }
        return [
            AnyView(hook(t, scene: scene(0))),
            AnyView(familiar(t, scene: scene(1))),
            AnyView(example(t.examples[0], scene: scene(2))),
            AnyView(example(t.examples[1], scene: scene(3))),
            AnyView(end(t)),
        ]
    }

    private static let red = Color(hex: 0xFE2C55)

    private static func top<V: View>(y: CGFloat, @ViewBuilder _ content: () -> V) -> some View {
        VStack(spacing: 18) { content() }
            .frame(width: Canvas.safe.width)
            .position(x: Canvas.safe.midX, y: y)
    }

    /// A message like a cropped chat screenshot: theirs (grey, with a name) or yours (blue).
    private static func sticker(_ s: Sticker) -> some View {
        VStack(alignment: s.from == nil ? .trailing : .leading, spacing: 12) {
            if let from = s.from {
                HStack(spacing: 12) {
                    Text(String(from.prefix(1)))
                        .font(.system(size: 28, weight: .heavy)).foregroundStyle(.white)
                        .frame(width: 54, height: 54)
                        .background(Color(hex: 0x8E8E93), in: Circle())
                    Text(from).font(.system(size: 32, weight: .bold)).foregroundStyle(.black)
                }
            }
            Text(s.text)
                .font(.system(size: s.text.count <= 3 ? 96 : 44, weight: .medium))
                .foregroundStyle(s.from == nil ? .white : .black)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 30).padding(.vertical, 20)
                .background(s.from == nil ? Color(hex: 0x007AFF) : Color(hex: 0xE9E9EE),
                            in: RoundedRectangle(cornerRadius: 32, style: .continuous))
            if s.from == nil {
                Text("Delivered").font(.system(size: 26, weight: .semibold)).foregroundStyle(Color(hex: 0x8E8E93))
            }
        }
        .padding(26)
        // Long messages wrap at a phone-like width; short ones ("k") hug their text.
        .frame(width: s.text.count > 28 ? 780 : nil, alignment: s.from == nil ? .trailing : .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 36, style: .continuous))
        .shadow(color: .black.opacity(0.3), radius: 20, y: 8)
    }

    // MARK: - Slides

    static func hook(_ t: Topic, scene: CalmScene.Style) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: scene)
            top(y: 380) { SlidesQuiz.box(t.hook, size: 68) }
            sticker(t.sticker)
                .rotationEffect(.degrees(-2))
                .position(x: Canvas.safe.midX, y: 1170)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func familiar(_ t: Topic, scene: CalmScene.Style) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: scene)
            top(y: 760) {
                SlidesQuiz.box("Sound familiar? 👀", size: 66, fill: red, ink: .white)
                Spacer().frame(height: 10)
                ForEach(t.familiar, id: \.self) { SlidesQuiz.box($0, size: 52) }
            }
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func example(_ e: Example, scene: CalmScene.Style) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: scene)
            top(y: 360) { SlidesQuiz.box(e.tag, size: 54, fill: Ink.violet, ink: .white) }
            SlidesTalk.typedCard(label: e.label, typed: e.typed, result: e.result,
                                 resultLabel: "Key Brain · \(e.tool)", good: true)
                .position(x: Canvas.safe.midX, y: 960)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }

    static func end(_ t: Topic) -> some View {
        ZStack(alignment: .topLeading) {
            CalmScene(style: .night)
            top(y: 400) {
                SlidesQuiz.box(t.end, size: 66)
                SlidesQuiz.box(t.tools, size: 44, fill: Ink.violet, ink: .white)
            }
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
            .position(x: Canvas.safe.midX, y: 1180)
        }
        .frame(width: Canvas.width, height: Canvas.height)
    }
}
