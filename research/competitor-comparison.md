# Key Brain (AiWriter) vs competitors

Researcher run, 2026-12-20. Built on `complaints.md` (2026-12-19: 1,055 reviews of 20 apps, 11 stores)
and a fresh read of the current working tree (uncommitted changes included).
Competitor prices come from web search of App Store listings and pricing pages. They vary by country
and date, so check the live store before quoting them anywhere public.

## 1. How the competitors rate (from `reviews.csv`)

These are the ~10 "most helpful" reviews per store page, not a random sample. Use for ranking only.

| App | Reviews | Avg ★ | 1–2★ share |
|---|---|---|---|
| AiKy | 12 | 2.67 | 58% |
| Writely | 40 | 2.88 | 55% |
| CorrectMe | 70 | 2.84 | 51% |
| AI Keyboard & Grammar Checker (Content Arcade) | 25 | 3.16 | 48% |
| QuillBot | 74 | 3.12 | 42% |
| Wordtune | 58 | 3.14 | 40% |
| SwiftKey | 110 | 3.26 | 35% |
| AI Keyboard Smart Writing | 70 | 3.59 | 30% |
| Grammarly | 110 | 3.57 | 27% |
| Gboard | 110 | 3.56 | 25% |
| TypeAI (Codeway) | 110 | 4.00 | 19% |
| TypeGenius | 47 | 4.28 | 11% |
| AnyWrite / Quikk | 29 / 28 | 4.66 / 4.79 | 0% / 4% (small samples, likely early-review bias) |

The worst-rated apps are the small AI keyboards with aggressive billing (CorrectMe, Writely, AiKy).
The big brands (Grammarly, Gboard, SwiftKey) lose stars mostly on bugs and Full Access, not on price.

## 2. Price

| App | Yearly | Monthly | Weekly | Other |
|---|---|---|---|---|
| **Key Brain** | **$29.99** (3-day trial) | $3.99 (3-day trial) | – | **Own Key $1.99/month, 1-week trial** (bring your own Gemini/ChatGPT key). Code also supports weekly and lifetime, not in the live offering |
| Grammarly (iOS) | $83.99 mobile-only / $139.99 full | $17.99–29.99 | – | Quarterly |
| QuillBot | ~$99.95 | $19.95 | – | Quarterly $39.95 |
| TypeAI | ~$29.99–39.99 | – | $3.99–4.99 | Lifetime in some stores |
| CorrectMe, Writely, others | not found | | | Reviews describe ~$90+/yr and weekly plans |

Key Brain prices are what the paywall showed from RevenueCat on 2026-12-20 (US store, simulator); an earlier draft used the code's placeholder prices by mistake.

**Read:** Key Brain is priced at or below the cheap AI keyboards and far under Grammarly and QuillBot.
Price is not where you win or lose. Reviews punish *surprise* billing, not the amount.
The Own Key plan ($1.99/month, 1-week trial) has no equivalent in any of the 20 apps.

## 3. Feature comparison against what reviewers ask for

✅ = Key Brain has it (seen in code) · ⚠️ = partly · ❌ = missing.
"Competitors" column is what the reviews say about the field, not a verified feature audit of each app.

| What users want (complaint #) | Competitors (from reviews) | Key Brain today |
|---|---|---|
| Honest trial terms, reminder before billing (C1) | Top source of 1★ rage: silent yearly charges, "charged after cancelling" | ✅ Fine print with trial end date and price; ✅ reminder 24 h before trial bills (`TrialReminder`, not tested end to end with a sandbox trial yet) |
| Try before paying (runner-up) | Blocked after 2–4 uses; hard paywalls; ads | ⚠️ No launch paywall, but only **1** free in-app rewrite (`FirstWinGate.freeRuns = 1`); keyboard AI needs a plan |
| Keeps working, support answers (C2) | "Something went wrong", bounced support emails | ⚠️ Contact support email with diagnostics in Settings; ❌ errors still developer text ("Server error 503: …", `APIError.swift`); ❌ error cards don't link to support |
| Keyboard stays alive (C3) | SwiftKey, Gboard, AI Keyboard Pro drop back to Apple keyboard, flicker, go blank after iOS updates | ❌ **No crash or memory telemetry** in either target (no MetricKit/Sentry/TelemetryDeck); no soak test |
| No forced Full Access (C4) | Grammarly, TypeAI, AI Keyboard Smart Writing require it | ✅ Typing works without it; ✅ standalone in-app writer; ✅ "Why Full Access?" card; ✅ AI locked on sensitive fields; ✅ `SensitiveDataMasker`; ⚠️ keyboard AI needs Full Access |
| Correct corrections (C5) | CorrectMe "always says no mistakes"; QuillBot changes meaning | ✅ Prompts target these failures; ✅ Undo; ✅ US/UK/CA/AU spelling; ❌ **no grammar regression test set** |
| Good basic typing | ~20 complaints: no swipe, lag, small keys | ✅ Learned words, next-word suggestions, autocorrect, emoji catalog; ❌ **no swipe/glide typing** |
| Local languages | Sinhala asked for repeatedly in the Sri Lanka Gboard store; UK spelling marked wrong | ✅ **Sinhala (phonetic + Wijesekara), Tamil (phonetic + Tamil99), Singlish → English** — none of the 20 apps offer this |
| No ads or nags | Ads on open, review prompts before first use, OneDrive/Bing banners | ✅ No ad SDK and no review prompt in the code |
| Lifetime option | Requested in AnyWrite and Writely 3★ reviews | ✅ Lifetime plan |
| Tone on the keyboard | Requested (TypeGenius) | ✅ Formal and casual on the keyboard rail; 11 tones in the app |
| Reply to incoming message | Users copy-paste between app and keyboard | ⚠️ `ReplySuggesting` exists; check how far it is wired into the keyboard |

## 4. Where Key Brain stands

**Clear advantages (lead with these on the store page and TikTok):**
1. **Sinhala, Tamil and Singlish → English.** No competitor in the set does this, and Sri Lankan users ask for it. This is the wedge.
2. **Honest billing:** visible trial end date, a reminder before it bills, Restore, lifetime option. It directly answers the #1 complaint.
3. **Privacy by choice:** works without Full Access, standalone writer, no AI on password/sensitive fields.
4. **Own Key plan ($1.99/month, 1-week trial).** Unique, cheap entry for power users.

**Where competitors still beat it, or where it would collect the same 1★ reviews:**
1. **No crash/memory telemetry.** Keyboard drop-back is complaint #3, and the extension loads ~100 KB letter-model data, fonts and an emoji catalog. You'd only learn about it from reviews. *Highest risk.*
2. **Developer-facing error messages.** That's exactly the "Something went wrong" pattern behind complaint #2.
3. **No swipe typing.** Users won't switch from Apple's keyboard or Gboard if basic typing feels worse.
4. **Keyboard AI is paid only.** In the app, free rewrites were raised to 3 on 2026-12-20, with a "free rewrites left" note.
5. **No grammar regression set.** The prompts look right, but nothing proves the model doesn't repeat the CorrectMe failure.

## 5. Kill check

**Keep going.** The 1–2★ complaints are mostly product and bug problems (billing UX, reliability, Full Access, wrong corrections), not price. Key Brain already answers several of them in code. The language wedge (Sinhala/Tamil/Singlish) is unserved. The risk isn't the idea; it's shipping without telemetry and then getting the same reviews as the field.

## 6. Recommended next builds (in order)
1. MetricKit (or TelemetryDeck) crash, hang and memory reporting in **both** targets, plus a 5-minute typing soak test.
2. Plain-language errors with Retry and Contact support (with `SupportReport` pre-filled) on every error card.
3. A grammar regression set: ~30 known-wrong sentences from the reviews, run against each engine before release.
4. ~~Raise free use to ~3 rewrites~~ Done 2026-12-20. Still open: a limited free keyboard AI trial.
5. Investigate swipe typing (large effort; check extension memory first).

## Still open
- Reddit "alternative to Grammarly keyboard" / "AI keyboard without full access" threads: not collected yet.
- Competitor feature claims above come from reviews only; no hands-on install of each app.
