# Hooks: how to make people stop, watch and share

TikTok decides in the first test (a few hundred viewers) by:
- how many stop scrolling in the first second,
- how many watch to the end (for a slideshow: how many swipe to the last slide),
- how many save, share or comment.

The hook decides the first; the rest of the post decides the others.

## 7 hook patterns that work for Key Brain

| Pattern | Example | Why it works |
|---|---|---|
| **Secret meaning** | "6 things your boss says that secretly mean something else 😬" | Curiosity, plus fear of missing something at work |
| **POV / it's me** | "POV: your boss sends a message full of big words" | Viewers see themselves, so they tag friends |
| **Numbered list + tease** | "#2 is passive-aggressive 💀" | They swipe or watch to find #2 |
| **You're doing it wrong** | "Stop writing 'Kindly do the needful' 🙅" | Mild challenge gets comments arguing back |
| **Before → after** | "My English at 9 am vs after Key Brain" | The payoff is promised, so they wait for it |
| **Number shock** | "I spent 45 minutes on a 3-line email" | A concrete, odd number feels true |
| **Only X will get this** | "Only people who think in Sinhala will get this 😭" | Identity, so it gets shared inside that group |

## Rules
1. **Hook in 1 second, max 10 words.** Big text, in the top half (clear of TikTok's caption).
2. **Promise something and pay it off at the end.** Keep the best item second or last, and tease it on the cover.
3. **The app comes last.** Lead with value or a laugh. The product is the answer on the final slide, never the hook.
4. **One idea per slide, readable in 2 seconds.** Short words, huge type.
5. **Ask for a comment.** End the caption with a question: "Which one has your boss sent you? 👇" Comments push reach more than likes do.
6. **Add a trending sound** when posting (TikTok's photo mode lets you pick one). A slideshow without sound gets less reach.
7. **Test 2–3 covers.** Post the same slides with a different cover a few days apart, and keep the hook that wins.

## Make it look native, not like an ad
- Background: a real-looking phone screenshot (chat, email, notes), not a branded design.
- TikTok-style text: bold black words on white boxes, or white on TikTok red.
- No logo or app name until the last slide.
- Give a reason to swipe (quiz question, then answer on the next slide) and a reason to comment (score, "which one…").

## Real-photo slideshow ✅ made, post this first (`Slideshows/real-photos/<lang>`, 6 slides)
Real photos of women stressed at their phones (Pexels, see `Slideshows/photos/SOURCE.md`), each with a painful question. The app comes in on slide 3:
1. "Do you rewrite every work message 5 times before sending it? 😩" (cover photo matched to the market)
2. "Does your boss reply "?" and you panic for an hour?"
3. **Meet Key Brain:** the AI keyboard that writes your English for you
4. Know what to say, but not in English? → type it in your language, tap ✦ To English
5. Your boss writes big words you don't get? → copy it, tap Simplify
6. Scared you'll sound rude? → pick a tone (Friendly · Formal · Confident) → search "Key Brain" on the App Store

Renderer: `render slides photo-en <folder>` (also `photo-ja`, `photo-es`, `photo-fr`, `photo-ar`). Run it from the project folder so the photos load.

- **en:** `Be honest, which one is you? 😩 1 or 2? 👇 #nonnativespeaker #officelife #english #corporatelife #TranslatedInMyHead`
- **ja:** `正直、どっちが自分？😩 1？2？👇 #英語 #ビジネス英語 #外資系 #あるある`
- **es:** `Sé sincero, ¿cuál eres tú? 😩 ¿1 o 2? 👇 #inglés #trabajo #oficina #expat`
- **fr:** `Sois honnête, c'est lequel toi ? 😩 1 ou 2 ? 👇 #anglais #travail #bureau #expat`
- **ar:** `بصراحة، أيهما أنت؟ 😩 ١ أو ٢؟ 👇 #انجليزي #وظيفة #عمل #مغترب`

## "Texting her in English" slideshow ✅ made (`Slideshows/texting-her/<lang>`, 6 slides)
Dating only: no boss or work messages (those are in the other slideshows). A guy at his phone; the English version uses rough English → polished, no Sinhala.
1. "She finally replied… and it's all in perfect English. Now what? 😳" (her message as a sticker, cover photo matched to the market)
2. "Typing… deleting… typing again for 20 minutes 😩 and she's still online 👀" (her: "Hello?? 😅")
3. **Meet Key Brain**
4. "Want to flirt… but don't know how in English? 😅" → 😏 Flirty: "Pretty good, but talking to you is the best part of my weekend 😏"
5. "Want to say something sweet… but it sounds cringe? 🥲" → 🌹 Romantic: "I really love talking to you every day. You make my days better 🌹"
6. "Out of things to say? 😶" → 💘 Pick-up Line: "Are you a keyboard? Because you're just my type 😏" + search "Key Brain" on the App Store

Renderer: `render slides flirt-en <folder>` (also `flirt-ja`, `flirt-es`, `flirt-fr`, `flirt-ar`).
Check in the live app that the Flirty, Romantic and Pick-up Line tones give replies like these before posting.

- **en:** `Be honest, how long did your last reply take? 😩👇 #texting #dating #crush #nonnativespeaker #TranslatedInMyHead`
- **ja:** `正直、最後の返信に何分かかった？😩👇 #恋愛 #英語 #LINE #あるある`
- **es:** `Sé sincero, ¿cuánto tardaste en tu última respuesta? 😩👇 #ligar #crush #inglés #citas`
- **fr:** `Sois honnête, ta dernière réponse t'a pris combien de temps ? 😩👇 #drague #crush #anglais #dating`
- **ar:** `بصراحة، كم أخذ منك آخر رد؟ 😩👇 #حب #انجليزي #كراش`

## Pain-point slideshow ✅ made: "Working in your second language" (`Slideshows/second-language/<lang>`, 9 slides)
Hits the real feeling, not the product: rewriting a message 5 times → boss replies "?" → translator gives weird English → typo right after sending → staying quiet in the meeting → someone with "better English" gets the credit → the turn: "You're not bad at English. You're doing your job in two languages at once. 💜" → what finally helped me (Key Brain).
Renderer: `render slides pain-en <folder>` (also `pain-ja`, `pain-es`, `pain-fr`, `pain-ar`).

Why it spreads: each slide is a private "that's me" moment, so people send it to friends and coworkers ("this is literally you"). Shares and "tag someone" comments push reach the most.

- **en:** `Which one hurts the most? 💔 Tag someone who works in their second language #nonnativespeaker #esl #officelife #corporatelife #TranslatedInMyHead`
- **ja:** `どれが一番わかる？💔 第二言語で働く友達に送ってあげて #英語 #外資系 #ビジネス英語 #あるある`
- **es:** `¿Cuál te duele más? 💔 Etiqueta a alguien que trabaja en su segundo idioma #inglés #trabajo #oficina #expat`
- **fr:** `Laquelle te parle le plus ? 💔 Identifie quelqu'un qui travaille dans une autre langue #anglais #travail #bureau #expat`
- **ar:** `أي واحدة تؤلمك أكثر؟ 💔 منشن شخص يعمل بلغته الثانية #انجليزي #وظيفة #عمل #مغترب`
- **Sound:** a slow, emotional trending sound (not a funny one).

## Quiz slideshow ✅ made: "Guess what your boss means" (`Slideshows/boss-quiz/<lang>`, 11 slides)
Hook screenshot → 4 × (question with A/B/C → answer) → score "comment your score" → copy + Simplify + Key Brain.
Renderer: `render slides quiz-en <folder>` (also `quiz-ja`, `quiz-es`, `quiz-fr`, `quiz-ar`).

- **en:** `I got 2/4 😭 be honest, how many did you get? 👇 #officelife #corporate #english #quiz #workhumor`
- **ja:** `正直、何問わかった？👇 私は2問 😭 #ビジネス英語 #英語クイズ #外資系 #あるある`
- **es:** `Yo saqué 2/4 😭 ¿y tú? 👇 #inglés #quiz #oficina #trabajo`
- **fr:** `J'ai eu 2/4 😭 et toi ? 👇 #anglais #quiz #bureau #boulot`
- **ar:** `أنا جبت ٢ من ٤ 😭 وأنت؟ 👇 #انجليزي #اختبار #وظيفة #عمل`

## Slideshow ideas (same template, more posts)
- "6 things your boss says that secretly mean something else" ✅ made (`Slideshows/boss-says/<lang>`)
- "5 English phrases that sound rude without you knowing" (e.g. "Do the needful" → "Could you please…")
- "Stop saying this in emails 🙅 Say this instead"
- "How to say 'I'm sick' to your boss: 3 levels" (casual → formal)
- "Your WhatsApp English vs your interview English"
- "English words that mean something else at work" (deadline, bandwidth, ping)

## Captions for the "boss says" slideshow
- **en:** `#2 hits different 💀 Which one has your boss sent you? 👇 #officelife #corporate #english #workhumor #TranslatedInMyHead`
- **ja:** `②が一番こわい 💀 上司に言われたことある？👇 #ビジネス英語 #英語 #外資系 #あるある`
- **es:** `La #2 duele 💀 ¿Cuál te ha mandado tu jefe? 👇 #inglés #oficina #trabajo #humor`
- **fr:** `La n°2 fait mal 💀 Laquelle ton boss t'a déjà envoyée ? 👇 #anglais #bureau #boulot #humour`
- **ar:** `رقم ٢ مؤلم 💀 أي واحدة أرسلها لك مديرك؟ 👇 #انجليزي #وظيفة #عمل #ضحك`
