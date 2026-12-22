# Complaints (source of truth)

Every feature answers one complaint here. Add new feedback (App Store reviews,
TestFlight, Reddit threads, support email) as it arrives, with a real quote.

**Source:** researcher run, 2026-12-19. 1,055 unique reviews of 20 competing apps
from 11 App Store regions (US, GB, CA, AU, NZ, IE, IN, SG, LK, ZA, PH). Of those,
321 are 1–2 star and 107 are 3 star. Raw data is in `reviews.csv` (gitignored).
**Caveat:** Apple's review RSS feed returned nothing, so these are the ~10 reviews
each regional store page shows (Apple's "most helpful" pick, not the most recent).
Counts are hand-tallied from reading every 1–2 star review. Use them to rank, not as exact figures.

## Competitors reviewed
Grammarly, Microsoft SwiftKey, Gboard, TypeAI (Codeway), AI Keyboard – Smart Writing,
CorrectMe, Proofreader AI, QuillBot, Grammar Checker & AI Keyboard (Invento),
Grammar Check Corrector (Tiny Leo), Writely, AI Keyboard Pro, Wordtune, Typeright,
TypeGenius, AnyWrite, AI Keyboard & Grammar Checker (Content Arcade), Type AI (360), AiKy, Quikk.

## Top complaints (1–2 star reviews)

| # | Complaint | Type | ~Mentions (of 321) | Answered by |
|---|-----------|------|--------------------|-------------|
| 1 | Billing traps: trial silently becomes a yearly charge, charged after cancelling, paid but premium never unlocks, refund refused | product | ~50 | ✅ Mostly. Reminders not yet seen firing on a device. |
| 2 | Stops working after you pay ("Something went wrong", stuck generating), and support never replies | bug | ~45 | ⚠️ Partly. See below. |
| 3 | Keyboard keeps dropping back to the Apple keyboard, flickers, crashes or shows blank, often after an iOS update | bug | ~35 | ❓ Unknown. Nothing measures it yet. |
| 4 | Forced to grant Full Access ("it can see my credit card") before anything works | product | ~23 | ⚠️ Partly. Typing works without it, but every keyboard AI tool is locked. |
| 5 | Wrong or useless corrections: says "no mistakes" on clearly wrong text, changes correct words, changes meaning | product | ~22 | ✅ Mostly. Test set: Gemini 30/30, Key Brain AI 29/30 (server prompt). |

### How AiWriter (Key Brain) answers each one today

Status checked against the code on 2026-12-19, rechecked 2026-12-20. ✅ = answered, ⚠️ = partly, ❌ = not yet.

**1. Billing traps**
- ✅ Paywall fine print states the trial length, its end date and the price after: "3-day free trial until Dec 5, then $39.99/year. Cancel anytime." (`PaywallViewComponents.swift` `finePrint`).
- ✅ Restore, Terms and Privacy links are on the paywall. "Manage" opens Apple's subscription page.
- ✅ If a purchase succeeds but Pro isn't active, the user is told to tap Restore (`PaywallError.notActivated`). Any active entitlement unlocks the app, "so a naming slip in the dashboard never traps a paying user" (`SubscriptionManager.access`).
- ✅ The $0.99 Own Key plan and lifetime plans are supported. Lifetime is shown as "One-time purchase. No subscription."
- ✅ ~~No reminder before the trial bills.~~ Fixed 2026-12-20: reminders before the trial ends and before monthly and yearly renewals, adjustable in Settings › Subscription › Payment reminders, plus Request a refund (see gap 2). Not yet seen firing on a device.
- ✅ ~~The hard paywall comes before the first win.~~ Fixed 2026-12-19: no paywall at launch; three free rewrites in the app, then the paywall (`FirstWinGate`). Onboarding also shows a ready answer for each tool picked.

**2. Stops working after paying, no support**
- ✅ Settings has a Support link (`AppLinks.support` → key-brain.vercel.app/support).
- ✅ Own Key users can bring their own Gemini/ChatGPT key, so they don't depend on Key Brain's server staying up.
- ❌ **Key Brain AI runs on a free-tier Gemini key: 15 requests a minute, shared by every user** (found 2026-12-20 by the grammar test run; request 16 got Google's "RESOURCE_EXHAUSTED", passed on by the server as a 500). With more than a handful of active users, tools fail for everyone. Needs a paid Gemini plan (or a queue/retry) on the server. The app now shows "Key Brain AI is busy right now. Wait a minute…" for it instead of "having trouble".
- ✅ Errors say what happened and what to do, in plain words: "You're offline…", "Key Brain AI is busy right now. Wait a minute…", "That text is too long for one go…". No status codes or server text on screen; those go in the support email (`APIError.supportCode`, `LastErrorLog`). The keyboard uses a short form. Added 2026-12-20.
- ✅ The app's error card has **Try again** and **Contact support**. Contact support opens an email with the version, plan and the error that just happened. It's hidden when the fix is the user's (no text, offline, text too long). Added 2026-12-20.
- ⚠️ Crash, hang and memory reports from MetricKit are kept on the phone and added to the Contact support email (2026-12-20). Nothing is sent to us automatically, so you still only see them when a user writes in.
- ✅ Settings › About › Contact support opens an email with the app version, iOS, device, plan, keyboard setup, AI engine and the last AI error (`SupportReport`, `LastErrorLog`). Never the user's text or keys. Added 2026-12-19.

**3. Keyboard drops back to Apple's keyboard / crashes**
- This is usually the extension being killed for using too much memory, or crashing. Nothing in the project measures either.
- ⚠️ Risk to check: `LetterModelData.swift` (~100 KB of source), fonts and emoji catalog load inside the extension. Since 2026-12-20 swipe typing adds `SwipeWordsData.swift` (~180 KB of source, about 2 MB once loaded, in the background on first use). Check memory on a device.
- ⚠️ The keyboard now records MetricKit crash/memory-limit reports and memory warnings with its memory use (2026-12-20). Still no test that types for a few minutes and checks it stays alive.

**4. Forced Full Access**
- ✅ Basic typing (English, Sinhala, Tamil) works without Full Access.
- ✅ Nothing is sent to Google or OpenAI until the user agrees in the app (`aiLock = .needsConsent`).
- ✅ The in-app AI Writer, Editing and Humanization screens work without the keyboard, which is the "standalone checker" people ask for.
- ⚠️ In the keyboard, every AI tool is locked without Full Access (`aiLock = .needsFullAccess` in `KeyboardViewModel`), because the App Group (and Pro status) can't be read. The README still says the demo model works without Full Access, which is now out of date (still true 2026-12-20).
- ✅ ~~The in-app writer sits behind the hard paywall.~~ Fixed 2026-12-19: three free rewrites first.
- ✅ The keyboard guide has a "Why Full Access?" card: what it's used for and what is never collected, in step with the privacy policy (`KeyboardGuideFullAccessView`). Added 2026-12-19.

**5. Wrong or useless corrections**
- ✅ The Grammar prompt names the exact failure from the reviews: fix every mistake, "don't rephrase sentences that are already correct," and return unchanged "only if there is truly no mistake" (`RefinePrompts.swift`).
- ✅ Improve, Rephrase and every tone are told to keep the meaning. Translation is told to watch negation and tense.
- ✅ Undo puts the original text back after any rewrite.
- ✅ Test set: `Scripts/grammar_eval/` has 30 sentences from the reviews and common learner mistakes (20 to fix, 6 already correct that must stay unchanged, 4 negation/meaning checks). `run.sh keybrain|gemini|openai` runs them through the real Fix Grammar path in a Debug build on a simulator; `score.py` marks them and fails the run if any case fails. Added 2026-12-20.
- ⚠️ **Runs on 2026-12-20:** Key Brain AI **29/30**: "Me no understand why this app say everything correct." comes back **unchanged** (the exact CorrectMe complaint). That's the server's grammar prompt, which isn't in this repo. Own Gemini key **30/30**, after a prompt fix: it had returned "I cant come to the party tonite sorry" untouched, treating "cant" as chat slang. The short-forms rule now says missing apostrophes and misspellings are mistakes (app built-in text and `Website/config/app.json`; live users get it once the website is redeployed). ChatGPT not run (no key saved).
- ✅ Settings › Language › English spelling: Automatic (from the iPhone's region), US, UK, Canada or Australia. Used in own-key prompts, applied to every AI result (`SpellingConverter`) and in the keyboard's suggestions (`WordSuggestions`). Added 2026-12-19.

### Gaps to build, in order
1. ~~**Move the paywall to after the first rewrite**~~ Done 2026-12-19: no launch paywall; three free successful rewrites in the app (raised from one on 2026-12-20), then the paywall on the next try (`FirstWinGate`). Keyboard AI still needs a plan.
2. ~~**Trial reminder notification**~~ 2026-12-20: monthly plans get reminders 5 days, 3 days and the day before each renewal, yearly plans 7 days before (`RenewalReminder`); trials one, the day before. The plan's dates (trial start/end, monthly or yearly, paid dates) are saved on the device at purchase (`SubscriptionDates`), so the first renewal reminders after a trial are scheduled when the trial starts, worded "if you kept your plan". Settings › Subscription › **Payment reminders** (2026-12-20): turn them on or off, pick the days (trial 1 or 2; monthly any of 7/5/3/1; yearly any of 30/14/7/3/1) and the time of day, and see the reminders scheduled. Settings › Subscription has Manage subscription and **Request a refund** (Apple's own refund sheet, or reportaproblem.apple.com). Done 2026-12-19: local notification 24 h before a renewing trial ends (`TrialReminder`, kept in sync on every RevenueCat update, removed if renewal is turned off), and a Today / reminder / plan-starts timeline on the paywall. The notification itself isn't tested end to end yet (needs a sandbox trial).
3. **Crash and error reporting for both targets**, including keyboard memory. Answers #2 and #3. *Half done 2026-12-20: MetricKit in the app and the keyboard (`MetricsReporter`) records crashes, hangs, memory-limit exits and daily peak memory, and the keyboard logs memory warnings with its memory use (`DiagnosticsLog`). The last 5 appear in the Contact support email. Still to do: a typing soak test, and a dashboard (reports stay on the phone until the user emails them). Keyboard reports only reach the app with Full Access on. Not yet seen with a real crash report: MetricKit doesn't deliver reports in the simulator.*
4. ~~**Plain-language errors with a Retry and a "Contact support" button**~~ Done 2026-12-20 for Key Brain AI errors and the app's result card. Own Key errors were already plain. Not yet: the keyboard has no Contact support (no room; it points to the app), the new messages are English only, and no real server failure has been seen on a device. Answers #2.
5. ~~**Full Access explainer** in the keyboard guide, and let the in-app writer be tried before paying.~~ Done 2026-12-19 (the free rewrite came with gap 1). Answers #4.
6. ~~**Grammar regression set**~~ *2026-12-20: Fix Grammar now spells out chat short forms (tmrw, u, wdym) and keeps contractions; Gemini 5/5 on the new cases. Needs the website redeployed and the server prompt updated.* Done 2026-12-20 (`Scripts/grammar_eval/`). Key Brain AI 29/30 (the fail needs the server's grammar prompt changed), own Gemini key 30/30. Run it on each engine before every release. Answers #5.
8. **Key Brain AI's server is on Gemini's free tier (15 requests a minute for all users).** Move it to a paid plan before launch. Answers #2.
7. ~~**English spelling setting** (US / UK / AU / CA / Sri Lankan English).~~ Done 2026-12-19: Sri Lanka and other non-North-American regions default to UK spelling. Key Brain AI's server prompts don't know the choice yet; the app converts its results. Answers #5 and the locale runner-up.

Close runners-up:
- **Paywall too soon / tiny free limits** (~22): blocked after 2–4 uses, "looking at options" burns the daily limit, 500-character cap, no skip button. *2026-12-20: the Write tab's signature card and its ready example text follow the onboarding answers (To English, then Fix Grammar, else another pick), so the first tap shows the tool they came for.* *2026-12-20: onboarding asks what they want help with and shows a tab for each (grammar, natural, to English, read messages, replies) with a ready answer. Real tries there are capped at 10 and don't use the 3 free rewrites (iOS and Android).*
- **Worse at basic typing than Apple's keyboard** (~20): no swipe/glide, lag, keys too small, no emoji or 🌐 key, doesn't learn my words. *2026-12-20: swipe typing for English added to the iOS keyboard (`SwipeDecoder`, 22.5k-word list; Settings › Swipe to type, on by default); ~92% right first time on made-up swipes, works in the simulator; not yet tried on a real iPhone or on Android. Key size, emoji, 🌐 and learned words were already there. Lag not measured.*
- **Language and locale gaps** (~19): US English only (UK/Canadian spelling marked wrong), no Sinhala, tone changer answers in French/Spanish, region-locked languages. **Directly relevant to Singlish → English.** The working tree already has Sinhala and Tamil keyboards (`KeyboardUI/Support/Sinhala*.swift`, `Tamil*.swift`), which answer this.
- **Ads, review nags and banners** (~10): opens straight into an ad, asks for a review before first use, OneDrive/Bing banners that can't be removed. *Checked 2026-12-20: Key Brain has no ads and never asks for a review.*
- **Lost work / no undo** (~6): a paste or a dropped connection erases paragraphs. *Checked 2026-12-20: Undo after any AI rewrite (app and keyboard). 2026-12-20: the Write tab's text is saved on the iPhone a moment after each change and when leaving the app, and comes back after the app is closed (`WorkspaceStore`; checked in the simulator).*
- **Copy-paste workflow** (~5): AI reply doesn't see the incoming message; users bounce between the app and the keyboard. *2026-12-20: a copied link is no longer offered to Reply, Simplify or Translate (iOS and Android).* *2026-12-20: the iOS keyboard has Cut, Copy and Paste: selected text shows them in the strip, a copied link offers "Paste link", the copied-message offer has a Paste button, and Cut leaves a Paste button. Needs Full Access. Reading the message being replied to isn't possible for any iOS keyboard. Tried in the app's keyboard preview, not yet in the real keyboard.*

### Quotes

**1. Billing traps**
- "I agreed to a free trial only but they took €9.99 immediately! Would not refund" (AI Keyboard Smart Writing, IE)
- "I signed up because the plan was advertised at around $8 per month. I did not realize that I would immediately be charged about $99 for an entire year." (QuillBot, US)
- "I paid for this app, and it shows as active in my Apple subscription settings. However, every time I open the app, it keeps asking me to pay again." (AiKy, US)
- "Automatically renews subscription without any notice resulting to unauthorized charges." (Wordtune, PH)
- "Advertisement and the character limitation are still there even after i paid for the pro." (CorrectMe, PH)

**2. Stops working after paying, no support**
- "It's disappointing to pay over $90 for a yearly subscription and now it's not working. I have sent email to get some feedback only for that email to bounce back." (CorrectMe, AU)
- "Just says Oops, Something Went Wrong Please try again." (Writely, CA)
- "App stopped working after a month. Paid the subscribtion for one year. Send an email to developer. No response!" (AI Keyboard Pro, CA)
- "I paid for the premium version, it never worked. Contacted support but no one responded." (QuillBot, IE)
- "The next day, every time I tired, I got this message « Something went wrong. Please try again later. »" (Wordtune, CA)

**3. Keyboard drops back / crashes**
- "SwiftKey keeps randomly switching back to the Apple/iOS default keyboard while I am actively using my phone." (SwiftKey, IN)
- "Everytime I try to switch to it, it immediately goes back to my normal keyboard!" (AI Keyboard Pro, US)
- "The keyboard keeps flickering on and off when typing a simple message and takes 3-4 second to load." (SwiftKey, SG)
- "After purchasing the premium the keyboard is just not working It shows a blank keyboard" (Type AI 360, IN)
- "The update with iOS26 has completely busted it." (Gboard, IE)

**4. Full Access / privacy**
- "You cannot use it, unless you give them full access to everything you've ever typed on your phone." (Grammarly, CA)
- "There should be a way to go in to the app and check grammar manually by typing what user wants." (Grammarly, LK)
- "Not sure why it can't just be used as a standalone app." (Wordtune, AU)
- "They won't allow you to use the keyboard with out it" (AI Keyboard Smart Writing, CA)
- "If there is feature of my phone I don't want to give others access to on my iphone it'd be my keyboard." (TypeAI, AU)

**5. Wrong or useless corrections**
- "i wrote a sentence with a very clear wrong grammar and tapped the "check grammar" function. to my horror, the comment read "amazing there were no mistakes! good job!"" (CorrectMe, SG)
- "No matter what you write, it always tells you that you're correct" (CorrectMe, IN)
- "The paraphrasing tool often changes the meaning of sentences instead of improving clarity" (QuillBot, CA)
- "It changes words that we're correct to incorrect words." (Typeright, AU)
- "The number of mistakes it has introduced to my writing, when it's supposed to be helping to find and fix them" (Grammarly, NZ)

## Missing features (3-star reviews)
- Choose tone right on the keyboard, without opening the app (TypeGenius).
- A plain "check this text" mode inside the app, with no keyboard or Full Access needed (Grammarly, Wordtune).
- Keep swipe/glide typing and normal autocorrect alongside the AI features (TypeAI, Grammarly).
- UK/Canadian spelling, and AZERTY/regional layouts (Grammarly, CorrectMe, TypeAI).
- Sinhala support, asked for repeatedly in the Sri Lanka store (Gboard).
- A one-time "lifetime" purchase as an option to subscriptions (AnyWrite, Writely).
- Emoji in rewrites; a full emoji picker, not just recently used (SwiftKey, TypeAI).
- Clear daily limits that only count actual use, not browsing options (TypeAI, Wordtune).
- No forced account / cloud sync banners (SwiftKey).

## What users love (4–5 star) — don't break these
Of 627 4–5 star reviews:
- **Saves time / fast** (~164) and **sounds professional in emails and work messages** (~165).
- **Grammar, spelling and punctuation fixed in place** while typing (~127), in any app without copy-paste.
- **Learns my words** (~39) and **multilingual typing** (~45).
- **Tone and rephrase** options (~35).
- **Confidence for non-native speakers, ADHD and dyslexia** (small but emotional segment): "It improves my way of communicating in English. And it helps me boost my confidence." (CorrectMe)

## Reddit / testers
- _TBD — "alternative to Grammarly keyboard" / "AI keyboard without full access" threads, TestFlight feedback_
