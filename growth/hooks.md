# Hooks: fresh start (21 Dec 2026)

Drafts only. Nothing here is posted, scheduled or sent. This replaces all earlier
TikTok content (`Marketing/TikTok`, `Marketing/New TikTok`, `Content-Plan-Complaints.md`);
those files are left on disk but are not used.

**No outlier scan behind these.** The TikTok scan was skipped (no sign-in), so these
formats are the growth agent's default list, not proven winners. Run the scan once
someone can sign in, and replace hooks whose format doesn't show up there.

## Rules
- Each hook answers one complaint from `complaints.md` (quote noted).
- Written the way you text a friend. 10 words or fewer on screen in the first second.
- **No app name or logo in the first second.** Name appears on the last slide / last 2 s only.
- Never name another app ("my old keyboard", "other AI keyboards" is fine).
- Every claim must be true today. Each hook has a **Check before filming** line.
- English account = native English speakers (grammar, tone, money, privacy).
  Language hooks (9, 10) are experiments for a **second account**.
- Calm drawn backgrounds, no stock photos of people.
- Nothing goes live before App Store approval of 1.0.

## Blocker before posting anything
Key Brain AI runs on Gemini's free tier: **15 requests a minute shared by all users**.
One post that takes off sends hundreds of people at once, and they'd all see
"Key Brain AI is busy". Move the server to a paid plan first (complaints.md, gap 8).

## Mix
8 English hooks on proven formats (80%) + 2 language experiments (20%).
Hooks 11–14 (Own Key, added 21 Dec) are mainly for the language account, Instagram
Reels for India, and price-sensitive viewers; on the US English account, use them
only as a follow-up ("too expensive? there's a $0.99 option").

| # | Complaint | Format | Account |
|---|---|---|---|
| 1 | C1 billing trap | Three-slide slideshow | English |
| 2 | C1 billing trap | Read a real complaint, then the fix | English |
| 3 | C5 says "no mistakes" | Screen recording + voiceover | English |
| 4 | C5 changes correct words | Side-by-side | English |
| 5 | C5 changes the meaning | Screen recording + voiceover | English |
| 6 | C4 Full Access | Three-slide slideshow | English |
| 7 | C4 Full Access | "I built this because I was annoyed" | English |
| 8 | Missing feature: tone on the keyboard | Person reacting to the problem | English |
| 9 | Missing feature: Sinhala | Screen recording, no voice | Language (experiment) |
| 10 | Language gaps: Hindi | Screen recording, no voice | Language (experiment) |
| 11 | Price / paywall too soon | Three-slide slideshow | Language + Reels |
| 12 | Price (setup looks hard) | Screen recording, no voice | Language + Reels |
| 13 | Subscription fatigue (C1) | Three-slide slideshow | Language + Reels; English as follow-up |
| 14 | C2 stops working, no support | Read a real complaint, then the fix | Language + Reels |

---

### 1. "free trial. forgot. $39.99 gone."
- **Complaint:** C1. "I agreed to a free trial only but they took €9.99 immediately!"
- **Format:** three-slide slideshow.
- **Slide 1 (hook):** "free trial. forgot. $39.99 gone." over a drawn bank notification.
- **Slide 2:** "what if it just… told you the day before?"
- **Slide 3:** Payment reminders screen (trial: 1 day before; yearly: 7 days before). Small line: "Key Brain".
- **Caption:** `has a "free trial" ever got you? 👇`
- **Proof in app:** Settings › Subscription › Payment reminders.
- **Check before filming:** see one reminder fire on a real iPhone (sandbox trial). Not seen yet.

### 2. Reading the review that started it
- **Complaint:** C1. "I paid for this app… every time I open the app, it keeps asking me to pay again."
- **Format:** read a real complaint (on screen, no app named), then show the fix.
- **First 3 s:** the quote in big text, voice reads it flat: "every time I open it, it asks me to pay again."
- **Then:** open the app, use 3 rewrites with no card asked; Restore button on the paywall.
- **End line:** "try it first. pay if you like it."
- **Proof in app:** `FirstWinGate` (3 free rewrites), Restore on the paywall.
- **Check before filming:** fresh install on a device, count the 3 free rewrites.

### 3. "it said no mistakes. there were three."
- **Complaint:** C5. "the comment read 'amazing there were no mistakes! good job!'"
- **Format:** screen recording + voiceover.
- **First 2 s:** a text full of mistakes, a green "No mistakes!" stamp (drawn, not a real app).
- **Then:** same text in the keyboard → Fix Grammar → all three fixed.
- **Voice:** "a grammar checker that says everything's fine is just a compliment machine."
- **Check before filming:** use a sentence that passes on **Key Brain AI**, not just own key.
  Do NOT use "Me no understand why this app say everything correct" (Key Brain AI leaves it unchanged, 29/30 run).

### 4. "I wrote it right. it 'fixed' it wrong."
- **Complaint:** C5. "It changes words that we're correct to incorrect words."
- **Format:** side-by-side.
- **Left:** a correct sentence turned wrong (drawn "other keyboard").
- **Right:** same sentence through Fix Grammar comes back unchanged.
- **Text:** "if it's already right, leave it alone."
- **Proof:** the 6 already-correct cases in `Scripts/grammar_eval/` stay unchanged.
- **Check before filming:** run that exact sentence on Key Brain AI on a device.

### 5. "I said I CAN'T come."
- **Complaint:** C5. "often changes the meaning of sentences instead of improving clarity"
- **Format:** screen recording + voiceover.
- **First 2 s:** "I can't make it tonight" → rewritten to "I can make it tonight 😊" (drawn). "my keyboard RSVP'd yes for me."
- **Then:** Rephrase / Friendly tone keeps "can't". Undo shown once.
- **Check before filming:** try 5 negation sentences on Key Brain AI with each tone; use one that keeps the meaning every time.

### 6. "why does my keyboard need to read everything?"
- **Complaint:** C4. "You cannot use it, unless you give them full access to everything you've ever typed."
- **Format:** three-slide slideshow.
- **Slide 1:** "why does my keyboard need to read everything I type??"
- **Slide 2:** "fair. so don't give it." Write tab: paste text, fix grammar, no keyboard, no Full Access.
- **Slide 3:** "normal typing works without it too. AI in the keyboard is your choice."
- **Honest limit:** AI tools *inside the keyboard* still need Full Access. Don't say "no Full Access needed" on its own.
- **Check before filming:** Write tab rewrite with the keyboard never added.

### 7. "I built this because I was annoyed"
- **Complaint:** C4 (+ C1). "Not sure why it can't just be used as a standalone app."
- **Format:** founder talking to camera (or voice over drawn scenes).
- **Hook:** "every AI keyboard wanted my card and my keystrokes before saying hi."
- **Body:** what you changed: try first, reminders before any charge, use it in the app without the keyboard.
- **Note:** you decide whether your face goes on camera; drawn scenes work too.

### 8. "sending this to my boss like 😬"
- **Complaint:** missing feature. "Choose tone right on the keyboard, without opening the app."
- **Format:** person reacting to the problem (drawn character is fine).
- **First 2 s:** a blunt message: "why isn't this done yet" with a 😬 face.
- **Then:** in the keyboard, tap Professional → "Just checking in on this. Any update on timing?"
- **Text:** "same message. fewer enemies."
- **Check before filming:** run it on Key Brain AI and use the real output word for word.

### 9. (experiment, language account) "kohomada" → කොහොමද
- **Complaint:** missing feature. "Sinhala support, asked for repeatedly in the Sri Lanka store."
- **Format:** screen recording, no voice, 8 s.
- **First 1 s:** big text "Singlish ලියන්න පුළුවන්ද?" (native check needed), fingers typing in English letters.
- **Then:** the word turns into Sinhala as you type; send it.
- **Check before filming:** type the exact words in the real keyboard on a device; native speaker reads the on-screen text.

### 10. (experiment, language account) "namaskar" → नमस्कार
- **Complaint:** language gaps (~19). "US English only… region-locked languages."
- **Format:** screen recording, no voice, 8 s.
- **First 1 s:** "Hindi likho, English letters se" (native check needed).
- **Then:** "namaskar, kaise ho" becomes Hindi; long-press the language key to show Marathi and Nepali too.
- **Check before filming:** Hindi/Marathi/Nepali aren't in build 14. Film only from the build that ships them.

---

## Own Key hooks (11–14)

**Facts to keep straight (from the app's own text):**
- Own Key prices (paywall in the simulator, US store, 21 Dec): **Own Key $1.99/month with a 1-week free trial**; Pro Monthly $3.99, Pro Yearly $29.99 (3-day trial). In **Sri Lanka, India, Pakistan and Brazil, Own Key is on the $0.99 price level** (about ₹99 in India), so slides for those viewers say "about $1/month" and never show the US price. Never call it "one-time".
- Every Key Brain tool runs on the user's own Gemini or ChatGPT key. Key Brain AI isn't included.
- Free Gemini keys have **daily limits**, and on the free tier **Google may use what you send to improve its products**. Say this in the caption or the last slide; don't hide it.
- If the user's key is busy, Key Brain may fall back to their other key or Key Brain AI.

**Own Key rules (on top of the rules above):**
- Never say "API key" or "BYOK" in the first 3 seconds. Say "your free Google AI key".
- **Never show a real key on screen.** Blur it, or use a made-up one.
- Compare against "AI keyboards" or "most AI apps", never a named app.

### 11. "$39.99 a year?? no."
- **Complaint:** paywall too soon / price ("blocked after 2–4 uses").
- **Format:** three-slide slideshow (made 21 Dec: `growth/slides/hook-11`).
- **Slides:** "paying for AI every month? 🤨 / what if the AI part was free" → "Google gives you a free AI key… so why pay someone else for AI?" → the Own Key card: "every tool for about $1/month. first week free" + Key Brain.
- **Caption note:** "free Google keys have daily limits, and Google may use what you send to improve its products."
- **Check before filming:** the Own Key price on the paywall in each target store (it changes by country).

### 12. "getting a free Google AI key takes 30 seconds"
- **Complaint:** price, plus the fear that setup is hard.
- **Format:** screen recording, no voice, timer in the corner.
- **Show:** Key Brain onboarding → **Get my free key** → Google AI Studio → **Create API key** → back in Key Brain, the paste card fills it in → first rewrite works.
- **On screen:** "0:00 … 0:30 done ✅"
- **Check before filming:** time it on a real iPhone with a fresh Google account. If it takes longer than 30 s, change the number, don't speed up the video. Blur the key.

### 13. "I'm not adding a 10th subscription"
- **Complaint:** C1 (subscription anger).
- **Format:** three-slide slideshow.
- **Slide 1:** a drawn Subscriptions list adding up to "$87/month 😵" with "not adding a 10th at $40/year".
- **Slide 2:** "ok but what if the AI part was already free?" (Google gives free AI keys.)
- **Slide 3:** the Own Key card from the real paywall (price column left out), "about $1/month. first week free. that's it." + Key Brain.
- **Made 21 Dec:** `growth/slides/hook-13`. The drawn list shows no prices or brands.

### 14. "it stopped working after I paid"
- **Complaint:** C2. "App stopped working after a month. Paid the subscribtion for one year. Send an email to developer. No response!"
- **Format:** read the real complaint, then the fix.
- **First 3 s:** the quote in big text, voice reads it flat.
- **Then:** "with your own key, it talks straight to Google from your phone. no middleman server to break."
- **Honest limit:** free keys still have daily limits. Don't say "never stops working".
- **Check before filming:** turn on Own Key on a device and confirm a rewrite works with Key Brain AI's server not involved (e.g. while it's returning "busy").
