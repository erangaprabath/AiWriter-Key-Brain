# Content plan: the complaints Key Brain now answers

Drafts only: nothing here is posted, scheduled or sent. Written 2026-12-20 from
`complaints.md` and the fixes shipped that day. Each post answers one complaint
real users left about other AI keyboards (counts are from 321 one- and two-star reviews).

**Before pushing any of this:** Key Brain AI runs on a free Gemini plan (15
requests a minute for *all* users). A post that works sends hundreds of people at
once, and they'd all see "Key Brain AI is busy". Move the server to a paid plan first.

## Rules (from Hooks.md and the growth brief)
- Hook in the first second, 10 words or fewer. No app name or logo until the last slide.
- One complaint per post. Never name another app ("other AI keyboards", "that green app" is fine).
- Every claim must be true today. Things not yet checked on a real iPhone are marked ⚠️ below: don't film them until they are.
- About 80% proven formats (POV, before → after, quiz slideshow), 20% experiments.
- Keep `#TranslatedInMyHead` on the series posts; these new ones can run as a second strand, **"Keyboards that respect you"**.

---

## Strand A: "Keyboards that respect you" (trust)

The reviews' biggest anger is money and broken promises. Few apps can say these
things, which is why they're worth saying.

### A1. "It charged me $40 and I never opened it" (billing traps, ~50)
- **Format:** slideshow, real-looking screenshots, 5 slides.
- **Hook (cover):** "My AI keyboard charged me $39.99. I never opened it."
- **Slides:**
  1. Cover, over a fake bank notification ("App Store −$39.99").
  2. "Free trial → forgot → yearly charge. Sound familiar?"
  3. "So here's what a fair one does:" Payment reminders screen: 1 day before the trial ends, 7 days before a yearly renewal.
  4. "You pick the days and the time. Or turn them off."
  5. "3 free rewrites before it asks for anything. Key Brain."
- **Caption:** `Has an app ever charged you after a "free" trial? 👇 #subscriptiontrap #freetrial #moneytips`
- **Proof in the app:** Settings › Subscription › Payment reminders; no paywall at launch (`FirstWinGate`).
- ⚠️ Film the reminder notification only once one has fired on a real iPhone (sandbox trial).

### A2. "Try it before you pay" (paywall too soon, ~22)
- **Format:** screen recording, 12 s, no voice.
- **Hook:** "An AI keyboard that lets you try it first?"
- **Beats:** onboarding → pick "Fix my grammar" → the demo tab already shows a fixed sentence with the changes highlighted → tap Try → real result. End: "3 free rewrites. No card."
- **Proof:** onboarding try-it tabs (`OnboardingTry`), 3 free rewrites.

### A3. "What happens when it breaks" (stops working, no support, ~45)
- **Format:** before → after, 2 phone screens side by side.
- **Hook:** "'Something went wrong.' That's it. That's the message."
- **After:** Key Brain's card: what happened in plain words, **Try again**, **Contact support** (email already filled in with the details).
- **Caption:** `Worst error message you've seen in an app? 👇`
- Hold this one until the server is on a paid plan, or the joke lands on us.

---

## Strand B: "Better than the keyboard you have" (typing basics, ~20)

### B1. Swipe typing (new) ⚠️ check on a real iPhone first
- **Format:** close-up thumb swiping, slowed down, the trail visible.
- **Hook:** "My AI keyboard didn't have swipe. So it got swipe."
- **Beats:** swipe "hello", the suggestion bar offers "help · hep", tap to swap, delete removes the whole word.
- **Caption:** `Swipe or tap? 👇 #swipetyping #iphonetips`

### B2. Cut, Copy, Paste on the keyboard (new) ⚠️ check in the real keyboard first
- **Format:** POV, 8 s.
- **Hook:** "POV: you finally don't have to long-press to paste."
- **Beats:** copy a link in Safari → open a chat → the keyboard says **Paste link** → tap. Select a sentence → Cut · Copy · Paste appear above the keys.

### B3. "The app closed and my message was gone" (lost work, ~6)
- **Format:** quick POV, 10 s.
- **Hook:** "POV: you wrote 3 paragraphs and the app closed."
- **Beats:** type a long reply in Key Brain's Write tab → swipe the app away → reopen → it's all there.
- **Proof:** checked in the simulator (`WorkspaceStore`).

---

## Strand C: the series, with today's fixes (`#TranslatedInMyHead`)

### C1. "tmrw, u, wdym" (grammar, ~22): fix episode
- **Hook:** "Your boss can't read 'wdym u cant come tmrw' 💀"
- **Beats:** the chat-speak message → tap Fix Grammar → "What do you mean you can't come tomorrow?" Contractions stay, so it still sounds like you.
- **Proof:** the short-forms rule, Gemini 5/5 on the test cases. ⚠️ The Key Brain AI server prompt doesn't have this rule yet: film it with a Gemini key, or update the server first.

### C2. "Fix every mistake, not just some" (says "no mistakes" on wrong text)
- **Format:** quiz slideshow, like `boss-quiz`.
- **Hook:** "Spot all 4 mistakes in 5 seconds 👀"
- **Slide 2:** "i has went to the meeting yesterday but nobody were their"; slide 3 the answer, with the 4 fixes highlighted in violet; last slide "Key Brain fixed all 4 in one tap."
- **Proof:** the exact sentence the Write tab shows for Fix Grammar.

### C3. Type in your language (already the best format; keep going)
- ⚠️ Not for the English account (its audience is native English speakers, who don't need To English). Kept for a later South Asian account: `TikTok/Slideshows/talk/en` (6 photo slides, `render slides talk-en`). Hook: "You know what to say… just not in English 😩" → translate apps sound like a robot → Singlish, Hinglish, Tanglish → Key Brain.
- **Caption:** `Singlish, Hinglish or Tanglish… which one do you type in? 👇 #TranslatedInMyHead #singlish #hinglish #tanglish #officelife #iphonetips`
- The To English card now names the user's language ("Type in Singlish or Sinhala…"). Make one version per language: Singlish, Tanglish, Hinglish, Roman Urdu, Arabizi, using each language's example sentence from the app.

---

### C4. "Sound right every time" (native English speakers) ✅ rendered
- `TikTok/Slideshows/sound-right/en` (6 slides, `render slides tone-en`), calm drawn backgrounds, no people.
- Hook: "Reread my message… why do I sound so rude? 😬" → Fix Grammar → 👔 Formal → 😊 Friendly → ✍️ Humanize → "Coming soon to iPhone".
- The rewrites are written examples: run each through the app before posting and swap in what it really gives.
- **Caption:** `Ever sent a text and instantly regretted the tone? 😬 #texting #worklife #grammar #emailtips #iphone`

### C5. "Grammar test: can you get all 4 right?" (asks the viewer) ✅ rendered
- `TikTok/Slideshows/grammar-test/en` (11 slides, `render slides grammar-en`): hook → 4 questions, each followed by its answer and a one-line rule (me and Sam / fewer vs less / affect vs effect / its vs it's) → score → Fix Grammar → coming soon.
- Answers: B, B, A, A. Pin a comment with them for people who skip ahead.
- **Caption:** `Be honest, how many did you get? 👇 #grammar #grammartest #english #quiz #didyouknow`

## Pre-launch (the app isn't on the App Store yet)
- Every slideshow's last slide now says "Coming soon to iPhone 🔔 Follow for launch day" instead of "Search Key Brain on the App Store".
- For the English account, post: `sound-right`, `mistakes`, `charged`, `boss-says`, `boss-quiz`. Hold `talk`, `real-photos`, `second-language` and `texting-her`: they're written for second-language speakers.

## App Store page updates (draft; submitting needs your OK)
- **New screenshot, "No surprise charges":** the Payment reminders screen with "1 day before your trial ends · 7 days before a yearly renewal". Answers the #1 complaint where buyers decide.
- **New screenshot, "Swipe, paste, and AI":** after the ⚠️ checks above.
- **Promotional text** (can change without review), English (U.K.):
  `Try it free first: 3 rewrites, no card. Reminders before any charge. Type in Singlish, Hinglish or Tanglish and send clear English in one tap.`
  (142 of 170 characters.)

## Measure (create `formats.md` from the fleet template when the first post goes out)
Log every post: hook, format, views, saves, "what app is this?" comments, installs, trials.
A format "works" after 3 wins in a row. Start with A1, C2 and C3: they use proven formats.
