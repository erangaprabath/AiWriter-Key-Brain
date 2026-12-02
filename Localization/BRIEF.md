# Key Brain: UI translation brief

Key Brain is an iPhone AI keyboard and app. People type their own language in
English letters (Singlish, Tanglish, Hinglish, Roman Urdu…) and Key Brain turns
it into clear, natural English. It also fixes grammar, rewrites, changes tone
(formal, friendly…), suggests replies to messages, and "humanizes" AI-written
text. Many users are not confident in English, so the interface must be
**simple, friendly, everyday language**: short sentences, common words, no
jargon, no overly formal or literary register. Use the polite-but-warm form a
modern consumer app would use in this language.

The first screens people see are a personal setup (onboarding): pick the app
language, give a first name, say how they type, try "To English" on a sample,
pick what they write and the tone they like, then "You're all set, %@! 🎉".
Make these warm and inviting.

## Files (all in this folder)

- `source.json`: list of `{"key": "...", "source": "English", "note": "context"}`.
- Write `tr/<LANG>.json`: ONE JSON object mapping every `key` to its
  translation: `{"<key>": "<translated text>", ...}`. Copy keys byte for byte
  (they are a file name, `|`, then the English).
- **Save as you go**: translate in batches of about 100 strings and after each
  batch merge them into `tr/<LANG>.json` (read the file if it exists, add the
  new ones, write it back). If you are interrupted, the work so far is kept;
  when resumed, run the checker and translate only the MISSING keys.
- Check: `python3 -I check.py <LANG>`. Fix everything it reports until it
  prints OK.

## Rules

1. **Placeholders must survive exactly**: `%@`, `%lld`, `%1$@`, `%2$lld`, … .
   Same count and same types. You may reorder them for grammar, but then use
   positional forms (`%1$@`, `%2$@`). Never translate or space out a
   placeholder. `%%` stays `%%`. In onboarding, `%@` is often the person's
   first name.
2. Keep line breaks (`\n`), emoji, and symbols such as `·`, `…`, `→`, `“ ”`,
   `/` where they make sense.
3. **Never translate** these names: Key Brain, Key Brain AI, Key Brain Pro,
   Pro, PRO, Own Key (a plan name), Gemini, Google, Google Gemini, ChatGPT,
   OpenAI, Google AI Studio, OpenAI Platform, App Store, iPhone, Keychain (you
   may add the iOS word in brackets), API (in "API key", translate "key"),
   and the typing-style names Singlish, Tanglish, Hinglish, Roman Urdu,
   Banglish, Manglish, Roman Nepali, Arabizi, Romaji. Website button names in
   quotes ("Create API key", "Create new secret key", "Billing") stay English
   because those websites show them in English.
4. **"To English"** is the main feature (turns what you typed into English).
   Translate it as a short label meaning "into English". "English" always means
   the English language.
5. **iOS terms must match Apple's own iOS translation in this language**:
   Settings, General, Keyboard, Keyboards, Add New Keyboard…, Allow Full Access,
   globe key, Copy, Paste, Share, Undo, Done, Cancel, Restore Purchases,
   Subscriptions, Language.
6. **Keyboard labels are tiny**: as short as possible: space, return, go,
   search, send, done, next, Undo, Rewrite, Tone, Reply, New, Switch, Improve,
   Grammar, Longer, and the tone names (Formal, Casual, Positive, Worried,
   Friendly, Relaxed, Direct, Confident). For return-key words use what iOS's
   own keyboard shows in this language when you know it.
7. Read each `note`: it explains context (button vs title, what `%@` is).
   "SIGNATURE" is a badge on the main feature card ("highlight"), not an email
   signature. "Humanize" means make AI text sound natural, as a person wrote it.
8. Prices, dates and numbers are filled in by the app; place the placeholder
   naturally. "Free trial", "Renews", "billed yearly", "Cancel anytime" should
   read like the App Store in this language.
9. Empty source → empty translation. A string that is only a placeholder
   (e.g. `%lld`) stays unchanged.
10. Sample chat messages in demos: translate naturally (a rough message stays
    rough and informal; its improved version clear and polite).
11. No explanations inside translations. Do not leave English unless rule 3
    says so, or it is the word people really use (e.g. "AI" or "app" in some
    languages).

When done, reply briefly: the checker result, which kinds of strings you kept
in English, and anything you were unsure about.
