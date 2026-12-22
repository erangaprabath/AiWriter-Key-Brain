# TikTok accounts for foreign markets

## The problem
TikTok shows a new video first to people near the phone that posted it, judged by its SIM, IP address and the account's region. An account run from Sri Lanka mostly reaches Sri Lankans, even if the video is in Japanese. To reach other countries:

1. **Language signals.** On-screen text, caption, hashtags and audio all in the target language. Every localized episode already does this.
2. **One account per market.** Don't mix languages on one account: the algorithm can't tell who the audience is.
3. **Paid reach by country.** TikTok Ads Manager (or Promote on a post) lets you choose the country. This is the reliable way to put a Sri Lankan-made video in front of Japan or the Gulf.
4. **Local creators.** A creator in the target country posts it to their own local audience.

Don't fake location with a VPN or a foreign SIM. It isn't reliable, and TikTok can limit accounts that keep switching region.

## Accounts (start with 2–3, add more once one works)

| Account | Audience | Videos | Why |
|---|---|---|---|
| `@keybrain` (main, English) | South Asians working abroad: Gulf (UAE, Qatar, Saudi, Kuwait), UK, Australia, Italy, Korea | `ep01`, `ep02`, `ep11` (Singlish) | Huge Sri Lankan and Indian workforce abroad that writes English at work every day |
| `@keybrain.jp` | Japan | `-ja` versions | High iPhone share, strong anxiety about writing English, users who pay |
| `@keybrain.arabic` | Gulf Arabic speakers | `-ar` versions | High iPhone share and spending; Arabizi typing is common |
| later: `@keybrain.es`, `@keybrain.fr` | Spain/LatAm, France/Quebec/West Africa | `-es`, `-fr` | Add once the first ones show what works |

Check that each handle is free when signing up; have fallbacks such as `keybrainapp`, `keybrain_jp`.

## Setting up each account
- Sign up yourself, with your own email or phone and your own password. Use a business email so you can manage several accounts.
- **Business account** (Settings → Account → Switch to Business account). It gives analytics, the website link and the ads tools. It can only use the commercial music library, which is fine because these videos have no music.
- Profile photo: the app icon. Name: `Key Brain`. Language and content all in that market's language.
- Link in bio: the App Store link with a campaign token per account, so App Store Connect shows which account brings downloads:
  `https://apps.apple.com/app/id<APP_ID>?pt=<PROVIDER_ID>&ct=tiktok-jp` (`tiktok-main`, `tiktok-ar` and so on). Find the provider ID under App Store Connect → Apps → Analytics → Campaigns.
- Make sure the app is available in every target territory (App Store Connect → Pricing and Availability).

### Bios (TikTok allows 80 characters)
- **Main:** `Think in your language. Send perfect English. ✨ AI keyboard for iPhone 👇`
- **Main, for native English speakers, before launch:** `Fix your grammar and tone in one tap ✨ AI keyboard for iPhone, coming soon 🔔` (until the app is out, there's no App Store link to point 👇 at)
- **ja:** `日本語で考えて、完璧な英語で送信 ✨ iPhone用AIキーボード 👇`
- **ar:** `فكّر بلغتك وأرسل بإنجليزية مثالية ✨ لوحة مفاتيح ذكية للآيفون 👇`
- **es:** `Piensa en tu idioma. Envía inglés perfecto ✨ Teclado IA para iPhone 👇`
- **fr:** `Pense dans ta langue. Envoie un anglais parfait ✨ Clavier IA iPhone 👇`

## Posting
- 3–4 videos a week per account for the first month, scheduled in that country's evening (TikTok Studio on the web can schedule posts):
  - Japan 19:00–22:00 JST = 15:30–18:30 Sri Lanka time
  - Gulf 19:00–22:00 GST = 20:30–23:30 Sri Lanka time
  - Spain/France 19:00–22:00 CET = 23:30–02:30 Sri Lanka time (schedule them)
- Pin a first comment that says where to get the app, in the account's language.
- Reply to comments in their language: replies get extra reach.

## Paid push (once a video does well organically)
- Boost the best video with **Promote** or as a **Spark Ad** in Ads Manager, so the ad keeps the post's likes and comments.
- Target: country, age 18–40, iOS only (the app is iPhone-only).
- Goal: website/app visits to the App Store link. Start small per country, keep what brings installs, stop the rest.
- Check Ads Manager's current minimum budgets before planning.

## Measuring
- TikTok analytics → Viewers → Countries shows whether the account really reaches the target country.
- App Store Connect → Analytics → Sources → Campaigns shows downloads per `ct` token.
- After 4 weeks, put more into the market with the most installs per view.
