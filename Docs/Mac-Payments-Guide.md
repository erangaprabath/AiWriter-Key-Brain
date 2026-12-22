# Selling Key Brain for Mac from the website: payments guide

Route: **Paddle** takes the payment on the website. **RevenueCat** tells the Mac app what
the person bought. The iPhone app already uses RevenueCat, so both apps share the same
entitlements: `keybrainpro` (Key Brain AI) and `keybrainownkey` (Own Key plan).

```
Website / app button → Paddle checkout → RevenueCat records the purchase
→ "Open Key Brain" link → Mac app redeems it → Pro or Own Key unlocked
```

Paddle is the **merchant of record**: it is legally the seller, so it charges, files and
pays VAT, GST and sales tax in every country, and handles refunds and chargebacks. It then
pays you. That's why Paddle and not Stripe on its own.

Legend: **[You]** you do this (accounts, bank details, legal, prices). **[Claude]** I build it.

---

## Phase 1: Decide (30 minutes) [You]

- [ ] **Prices.** Write them down, monthly and yearly:
  - Key Brain Pro for Mac: higher than the iPhone Pro (your decision).
  - Own Key plan for Mac: the same as the iPhone Own Key plan.
- [ ] **Free trial?** For example 7 days on Pro. Paddle supports trials.
- [ ] **One subscription for iPhone and Mac?** Fine to skip for launch. It needs sign-in
  (Phase 6).
- [ ] **Refund policy.** Paddle requires one, for example "14 days, no questions asked".

## Phase 2: Paddle account (1–3 days, mostly waiting) [You]

1. Sign up at paddle.com for **Paddle Billing**, not "Paddle Classic". RevenueCat only
   works with Billing.
2. **Before you go further,** ask Paddle support whether they pay out to a **Sri Lankan**
   seller and bank account. If not, use Lemon Squeezy instead (see the end of this guide).
3. Complete **verification**:
   - Your ID and business details. A sole trader is usually fine.
   - The website: Paddle checks `key-brain.vercel.app`. It must show clear **pricing**, the
     **Terms**, the **Privacy Policy**, the **refund policy** and a **contact email**. I'll add
     the pricing and refund pages first (Phase 4).
   - Payout method: bank transfer or Payoneer, whichever Paddle offers for Sri Lanka.
4. While verification runs, use the **Paddle Sandbox** (test mode). Everything below can be
   built and tested there with test cards.
5. **Catalog → Products:** create two products, each with a monthly and a yearly price:
   - `Key Brain Pro for Mac`
   - `Key Brain Own Key for Mac`
6. **Developer tools → Authentication:** create an API key for RevenueCat. Paste it into
   RevenueCat only, never into chat.

## Phase 3: RevenueCat (1 hour) [You, I can guide you click by click]

1. In your existing RevenueCat project, add the **Paddle** web app config and connect it
   with the Paddle API key.
2. Import the Paddle products. Attach them to the existing entitlements:
   - Pro for Mac → `keybrainpro`
   - Own Key for Mac → `keybrainownkey`
3. Create an **Offering** for Mac, for example `mac_default`, with the packages
   (monthly and yearly for each plan).
4. Turn on **Web Purchase Links** for that offering. You get a hosted checkout link.
5. Turn on **Redemption Links**, and set the URL scheme to `keybrain`. After paying, the
   success page then offers "Open Key Brain", which opens the Mac app and unlocks it.
6. Add a **macOS app** in RevenueCat and send me its **public** API key (`appl_…`). The
   public key is safe to put in the app; secret keys never go in the app or in chat.

## Phase 4: The work I do [Claude]

Mac app (needs your OK to add the RevenueCat package, `purchases-ios`):
- [ ] Add RevenueCat, set up with the public macOS key. Each Mac gets an anonymous user ID.
- [ ] **Paywall:**
  - Settings › AI and the Welcome's AI step: **Get Pro** and **Get Own Key plan**.
  - Both open the Web Purchase Link in the browser.
- [ ] Register the `keybrain://` URL scheme. Opening the redemption link unlocks the plan,
  and the island shows "Pro unlocked".
- [ ] **Entitlement checks:**
  - Replace the current `MacEntitlement.hasPro` check with the RevenueCat `keybrainpro`
    entitlement.
  - Put the own-key option behind `keybrainownkey`, with a short grace period offline.
- [ ] **Restore Purchases**, **Manage subscription** (Paddle's customer portal link), and
  clear messages when a plan ends.
- [ ] Keep the debug unlock for testing only (it already exists).

Website:
- [ ] A **Pricing** section on the Mac page with both plans and Buy buttons (Web Purchase Links).
- [ ] A **refund policy** page, and pricing and refund links in the footer (Paddle checks these).
- [ ] A "**Thanks, open Key Brain**" page as the checkout success page.
- [ ] **Terms of Use:**
  - A Mac section naming Paddle as the seller (merchant of record).
  - Mac subscriptions, renewals and cancellation through Paddle.
  - Your governing-law country (the current `[Country]` placeholder).
- [ ] **Privacy Policy:** add Paddle (payments) and RevenueCat (Mac subscriptions).

## Phase 5: Test, then go live [You + Claude]

1. **Sandbox:**
   - Buy each plan with Paddle's test card.
   - Check that it unlocks, Restore works, cancelling works and a refund locks it again.
2. **Developer ID:** in your Apple Developer account, create a **Developer ID Application**
   certificate. You need a paid Apple Developer membership, which you already have for
   iPhone.
3. **Signed DMG:** I build a signed DMG and notarize it with Apple (`notarytool`). You
   create an app-specific password for this and enter it yourself in Terminal or Keychain.
4. Upload the DMG to `Website/downloads/Key-Brain.dmg`, or a release host.
5. **Go live:**
   - Once Paddle approves the account, switch RevenueCat to **live** Paddle.
   - Replace the sandbox links on the website.
   - Do one real purchase yourself, then refund it.

## Phase 6 (later): One subscription across iPhone and Mac [optional]

RevenueCat can share a subscription only if both apps use the **same user ID**:
1. Add **Sign in with Apple** to both apps.
2. Log in to RevenueCat with that user ID (`Purchases.logIn`).
3. Then iPhone Pro unlocks Mac Pro, and the other way round.

Decide pricing first: the Mac Pro costs more than the iPhone Pro, so either Mac Pro
includes iPhone Pro, or keep them separate.

---

## Costs (check current pricing before launch)

| | Fee |
|---|---|
| Paddle | about 5% + $0.50 per sale (includes card fees and global tax handling) |
| RevenueCat | free up to $2.5k a month in tracked revenue, then about 1% |
| Apple | nothing for website sales. Developer ID signing is included in the membership |

## Alternative: Lemon Squeezy licence keys (no RevenueCat)

Use this if Paddle won't pay out to Sri Lanka, or you want it simpler:
- **How it works:** the customer buys on your site and gets a **licence key** by email. They
  paste it into Key Brain › Settings, and the app checks it with Lemon Squeezy's licence API.
- **Seller:** Lemon Squeezy is also merchant of record, and lists Sri Lanka for bank payouts.
- **Downsides:** separate from the iPhone subscriptions, so no shared plan later, and no
  RevenueCat dashboard.

## What I need from you to start Phase 4

1. Your **yes** to add the RevenueCat package to the Mac app.
2. The **prices** and trial (Phase 1).
3. Paddle Sandbox and RevenueCat set up (Phases 2–3), and the **public** macOS RevenueCat key.

Never send secret keys, passwords or bank details in chat. Enter them only in Paddle,
RevenueCat or Apple's own pages.
