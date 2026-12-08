# My Wallet by Nestiy: App Store submission guide

Everything to check, paste or choose in App Store Connect (https://appstoreconnect.apple.com), in
order. Bundle ID `com.nestiy.mywallet`, **iPhone only**. Versions 1.0.0 and 1.0.1 are released; the
update is **version 1.0.2**, TestFlight build **38**.

## Version 1.0.3 (the update): what to change in App Store Connect

1.0.2 is approved. 1.0.3 fixes "View All Alerts".

1. App Store tab → **+** next to "iOS App" → version `1.0.3`.
2. **What's New in This Version** (paste):

```
• "View All Alerts" now opens the full list of groups that are over budget. Tap a group to see its transactions.
• Small improvements and fixes.
```

3. Screenshots: keep the ones from 1.0.2 (the Glass look).
4. App Privacy: no change.
5. Build: choose the 1.0.3 build from TestFlight. Review notes: same as 1.0.2 (Step 5h).
6. Version Release: "Manually release this version".

## Earlier: version 1.0.2 (approved)

1. App Store tab → **+** next to "iOS App" → version `1.0.2`.
2. **What's New in This Version** (paste):

```
• Carry forward: see what was left over (or overspent) in last month's budget and bring it into this month with one tap, or let it happen automatically every month.
• When your account reaches a limit, the message now tells you where to manage your account.
• Small improvements and fixes.
```

3. Screenshots and artwork: keep the ones from 1.0.1 (nothing to change).
4. **App Privacy** → Edit, add one data type, then **Publish** before submitting:
   *Usage Data → Product Interaction*: Used for **Analytics** and **Third-Party Advertising**;
   Linked to the user's identity **No**; Used for tracking **No**. Everything else stays.
5. Build: choose build **38**. Review notes: paste the new text in Step 5h (last paragraph changed).
6. Version Release: "Manually release this version".

## Earlier: version 1.0.1

### Version 1.0.1 (released): what was changed

1. App Store tab → **+** next to "iOS App" → version `1.0.1`.
2. **What's New in This Version** (paste):

```
• Share any expense: split it equally, by percentage or exact amounts, and send a link by WhatsApp, SMS or any app. Your receipt goes with it.
• Only your own share counts in your spending and cash flow.
• New Owe and Owed lists: see who you owe and who owes you, with totals.
• Shared groups: add members, and each expense chooses how it's split.
• Your settings, bank email alerts and found transactions now follow you to every phone you sign in on.
• Your own quick labels, money in or out on any group, and close groups you no longer use.
• A fresh look: meet Eggi, colourful new charts and tidier group tiles.
```

3. Screenshots: delete the old ones and upload the new **01 to 09** (Step 5a). Featuring artwork:
   upload the new Header and Search Results images (Step 5a+).
4. **App Privacy**: update it as in Step 3 (new: Emails or Text Messages, Other Data), then
   **Publish** it before submitting.
5. Build: choose build **22**. Review notes: paste the new text in Step 5h.
6. Make sure nestiy.com runs website **v102** before you press Submit.
7. The demo account (Step 0) should have a shared transaction and a shared group, so the reviewer
   sees Owe/Owed and "Your share" with data (add them once v102 is live).
8. Apple's "ITMS-90725 SDK version" email is only a reminder for April 2027; it doesn't affect review.

## The story for App Review

My Wallet is the **free mobile companion of nestiy.com**. It shows and edits the same budgets and
transactions as the website, with the same Nestiy account. It has **no in-app purchases**. It never
shows prices, plans, memberships or anything to buy, and it never points anywhere to buy. When an
account reaches one of its limits, the app only says which limit was reached.

This fits Apple guideline **3.1.3(f), "Free stand-alone apps"**: a free app that goes with a paid
web service needs no in-app purchase, as long as there's no purchasing inside the app and no call
to action to buy outside it. Keep it that way in every update: no prices, plans, memberships, Pro,
"upgrade" or links to buy in the app, its screenshots or its App Store text.

## Files you upload (folder `store/`)

| What | File(s) | Size |
| --- | --- | --- |
| Screenshots, iPhone 6.9" (required) | `store/appstore/iphone-large/01-home.png` … `09-share.png` | 1320 × 2868 |
| Screenshots, iPhone 6.3" (optional) | `store/appstore/iphone/01-home.png` … `09-share.png` | 1206 × 2622 |
| Featuring artwork, Header | `store/featuring/header-5244x2950.png` | 5244 × 2950 |
| Featuring artwork, Search Results | `store/featuring/search-results-3840x1646.png` | 3840 × 1646 |
| App icon (only if a form asks; normally it comes from the build) | `store/appstore/app-icon-1024.png` | 1024 × 1024 |

No iPad screenshots: the app is iPhone-only. No review screenshots: there are no in-app purchases.

---

## Step 0. Before you start (checklist)

- [ ] **Website v81 is live on nestiy.com** (asked of the website team; it builds on v80).
      Check https://www.nestiy.com/terms.html: section 5.1 names only My Grocery, not My Wallet.
      Check https://www.nestiy.com/privacy-policy.html: section 16 is "My Wallet (iPhone app)" and
      says the app has no payments.
- [ ] **Live `api/config.php`:** `com.nestiy.mywallet` is in `apple_client_ids` (needed for Sign in
      with Apple). Change only that line.
- [ ] **On TestFlight build 12, sign in all three ways:** Sign in with Apple, Google and email.
      Sign in with Apple failing is the most common rejection.
- [ ] **Demo account for App Review:** a normal nestiy.com account you keep, e.g.
      `appreview@nestiy.com`, with a strong password. Add 4–6 groups and a few transactions
      (Groceries, Dining out, Transport, Bills, Salary). Sign in to it once on build 12 to check.
- [ ] **Links in the app open** (Settings): About Us, Privacy Policy, Contact Support (opens Mail,
      or the nestiy.com contact form when the phone has no Mail account).
- [ ] **https://www.nestiy.com/#contact** shows the contact form and email (it's the Support URL).
- [ ] **No subscriptions or in-app purchases for My Wallet:** if you created "Nestiy Pro"
      subscriptions for My Wallet in App Store Connect (Monetization → Subscriptions), leave them
      unsubmitted (or remove them) and don't add them to the version.
- [ ] **Agreements:** App Store Connect → Business → Agreements. Nothing should be "Pending" or
      waiting for your signature (this can also hold up review of your other apps).

---

## Step 1. App Information (left menu → General → App Information)

| Field | Value |
| --- | --- |
| Name (30 max) | `My Wallet by Nestiy` |
| Subtitle (30 max) | `Budgets, spending & cashflow` |
| Primary category | Finance |
| Secondary category | Productivity |
| Content rights | "No, it does not contain, show, or access third-party content" |
| Age rating | 4+ (step 4) |

No App Store Server Notifications needed (nothing is sold in the app).

---

## Step 2. Pricing and Availability (left menu → Monetization → Pricing and Availability)

- Price: **Free** (USD 0). No in-app purchases.
- Availability: all countries and regions (or only those you want).
- "iPhone and iPad Apps on Apple Silicon Macs": choose **Do not make available** (simplest; the
  app is built for iPhone).

---

## Step 3. App Privacy (left menu → App Privacy)

- **Privacy Policy URL:** `https://www.nestiy.com/privacy-policy.html` (section 16 is My Wallet)
- **Do you or your third-party partners collect data from this app?** Yes

Choose these data types. For **every** one the answers are the same:
*Used for:* **App Functionality** only. *Linked to the user's identity:* **Yes**. *Used for tracking:* **No**.

| Category | Data type | Why |
| --- | --- | --- |
| Contact Info | Name | The account's display name |
| Contact Info | Email Address | The account's sign-in email (also from Apple or Google sign-in) |
| Financial Info | Other Financial Info | Budgets, income targets and the transactions the user adds |
| User Content | Photos or Videos | Bill or receipt photos the user attaches |
| User Content | Other User Content | Notes on transactions; names of people a transaction is shared with; the app's settings |
| User Content | Emails or Text Messages | Bank alert emails' amount, date, sender and a short extract, for transactions found but not yet added (bank email alerts, optional) |
| Other Data | Other Data Types | The bank email alerts' inbox address and app password (stored encrypted), so every phone the user signs in on can check it |
| Identifiers | User ID | The Nestiy account ID |

**Plus one more (from version 1.0.3, Firebase Analytics for Google Ads install counting):**
*Usage Data → Product Interaction*: *Used for:* **Analytics** and **Third-Party Advertising**
(installs measured for Google Ads). *Linked to the user's identity:* **No**. *Used for tracking:* **No**.
(Firebase Analytics without the advertising ID, no ad personalisation, no screen tracking: it only
records the app's first open.)

Do **not** choose: Location, Contacts, Browsing/Search History, Health, other Usage Data, Diagnostics,
Device ID, Advertising Data, Purchases or Payment Info.
- Purchases, Payment Info: the app sells nothing and handles no payments.
- Contacts: the names a transaction is shared with are typed in by the user; the app doesn't read
  the phone's contacts.
- Emails: the bank email alerts read the user's email on the device. Only the transactions found
  (amount, date, sender, a short extract) are kept with the account, so they're declared above.

**Tracking:** No (no ads in the app, no advertising ID, no data brokers; Firebase Analytics only counts installs, not linked to the user). Then **Publish**.

---

## Step 4. Age Rating (App Information → Age Rating → Edit)

Answer **None** / **No** to everything:

| Question | Answer |
| --- | --- |
| Parental controls, age assurance | No |
| Unrestricted web access | No (in-app pages are only nestiy.com's About, Privacy Policy and contact form) |
| User-generated content shared with others | No (each user's data is private) |
| Messaging or chat | No |
| Advertising | No |
| Violence, sexual content, profanity, horror, drugs, alcohol, tobacco | None |
| Medical or wellness topics | No |
| Gambling, simulated gambling, contests, loot boxes | None / No |

Result: **4+**.

---

## Step 5. Version page (left menu → iOS App → 1.0 Prepare for Submission)

### 5a. Screenshots

Upload **01 to 09** in order (drag them in; App Store Connect keeps the file order).

| Tab in App Store Connect | Folder | Size | |
| --- | --- | --- | --- |
| iPhone 6.9" (or "iPhone with Dynamic Island, large") | `store/appstore/iphone-large/` | 1320 × 2868 | required |
| iPhone 6.3" | `store/appstore/iphone/` | 1206 × 2622 | optional (App Store Connect scales the 6.9" ones) |

| # | Caption on the image |
| --- | --- |
| 01 | See where your money goes |
| 02 | Budgets that warn you early |
| 03 | Daily totals, at a glance |
| 04 | Add a spend in seconds |
| 05 | Bank alerts, added for you |
| 06 | Track every income |
| 07 | Week, month, year or all |
| 08 | Light and dark themes |
| 09 | Split a bill, send a link |

No App Preview video needed.

### 5a+. Header and Search Results artwork

In the artwork box with the **Header** and **Search Results** tabs:
- **Header** tab → **Upload** → `store/featuring/header-5244x2950.png`
- **Search Results** tab → **Upload** → `store/featuring/search-results-3840x1646.png`

Then **Preview** to check the crop. The artwork has no text: Nestiy celebrating, the wallet icon
artwork, coins and the home graph's glowing lines. The important parts are in the middle, so
Apple's crops keep them. To make them again: `python3 store/feature_art.py`.

### 5b. Promotional text (170 max)

```
See where your money goes. Budgets that warn you early, colourful cash flow charts, bills split with friends by link, and who owes whom, all in one place.
```

### 5c. Description (4000 max)

```
My Wallet brings your nestiy.com budgets to your phone. Sign in with your Nestiy account and keep your spending on track wherever you are, with Nestiy, your friendly helper, by your side.

BUDGETS THAT WARN YOU EARLY
• Make a group for each kind of spending, like Groceries, Dining out or Transport, with a budget that resets every day, week, month or year, or never
• A warning sign when you've used 90% of a budget, and an alert when you go over
• Recurring bills and transactions you add ahead are counted, so you see what's coming
• Look at a week, a month, a year or everything, and step back or ahead in time

SEE WHERE YOUR MONEY GOES
• Colourful charts of your income, spending and cash flow for the period you choose, counting what's still to come
• Every day's spending totalled, with what's still to come shown ahead
• Hide all amounts with one tap when others are around

ADD A SPEND IN SECONDS
• Tap the + on Expenses or Income, choose a group from its icon and pick a quick note like Dining, Drinks, Groceries or Transport
• Repeat bills and salary automatically every week, month or year
• Pick the date on a calendar that shows your country's public holidays
• Attach a photo of the bill or receipt
• Your own quick labels: add, remove and reorder them

SPLIT BILLS WITH FRIENDS
• Share any expense: split it equally, by percentage or by exact amounts, and send a link by WhatsApp, Messages or any app. Your receipt goes with it, and friends don't need the app
• Only your own share counts in your spending and cash flow
• Owe and Owed: see who you owe and who owes you, with totals, and mark who has paid
• Shared groups: add members, and everyone sees who paid, each person's share and who pays whom

BANK ALERTS, ADDED FOR YOU (OPTIONAL)
• Turn on Bank email alerts and My Wallet reads your bank's transaction alert emails on your phone
• Each transaction waits in Automatic Transactions for you to check and add to a group
• Your settings follow you to every phone you sign in on; the email app password is stored encrypted and used only by your own devices

INCOME TOO
• Track salary, side jobs and other income against your targets

ONE ACCOUNT, EVERYWHERE
• Sign in with Apple, Google or email
• Your budgets sync with nestiy.com and the My Grocery app
• Light and dark themes
• No ads, no tracking

Terms of Use: https://www.nestiy.com/terms.html
Privacy Policy: https://www.nestiy.com/privacy-policy.html

Questions or ideas? Write to hello@nestiy.com. We'd love to hear from you.
```

### 5d. Keywords (100 max, comma separated, no spaces after commas)

```
budget,expense,spending,money,tracker,finance,cashflow,income,bills,savings,planner,receipt,bank
```

### 5e. URLs and copyright

| Field | Value |
| --- | --- |
| Support URL | `https://www.nestiy.com/#contact` |
| Marketing URL (optional) | `https://www.nestiy.com` |
| Copyright | `2026 Nestiy` |

### 5f. Build

Build → **+** → choose build **38** (version 1.0.2). It won't ask about encryption:
`ITSAppUsesNonExemptEncryption` is NO in the app (only the standard HTTPS built into iOS).

There is no "In-App Purchases and Subscriptions" section to fill in. If App Store Connect shows
one, leave it empty.

### 5g. General App Information

- App icon: from the build.
- Version: `1.0.2`
- Copyright: `2026 Nestiy`
- Routing app coverage file: none.

### 5h. App Review Information

| Field | Value |
| --- | --- |
| Sign-in required | **Yes** |
| User name | the demo account email (step 0), e.g. `appreview@nestiy.com` |
| Password | its password |
| Contact: first and last name, phone, email | yours |
| Attachment | none needed |

**Notes** (paste):

```
My Wallet is the free mobile companion of nestiy.com, our budgets and spending website: it shows and edits the same budgets and transactions as the website, with the same Nestiy account (also shared with our My Grocery app). The demo account above has sample groups and transactions.

Sign-in: email, Sign in with Apple and Sign in with Google are on the sign-in screen. New users can also create a free account in the app. To delete an account: Settings → Delete Account.

Account limits: the app contains no in-app purchases and no prices, plans, memberships, or links or calls to action to buy anything (guideline 3.1.3(f)). Nestiy accounts have usage limits (5 new transactions a day, 1 recurring expense and 1 recurring income, and 10 transactions from bank emails a month), which the website sets for each account. When one is reached, the app only shows a notice saying which limit was reached and the plain-text line "Manage your account at nestiy.com" (not a link).

Bank email alerts (Settings → Bank email alerts) are optional and off by default. If the user turns them on, the app connects to the user's own email account over IMAP directly from the device, using an app password the user creates with their email provider (e.g. Gmail). It reads only emails from bank addresses the user lists, never changes or deletes emails, and shows each transaction in "Automatic transactions" on Home for the user to check and add. So that every device the user signs in on works the same, the settings, the transactions found but not yet added, and the email app password are kept with the user's Nestiy account; the password is stored encrypted and used only by the user's own devices. Nothing else from the inbox is sent to our servers. Testing this needs a real mailbox with bank alerts, so the screenshots show it with sample data.

Sharing (optional): on any transaction, "Share with others" lets the user split it equally, by percentage or by exact amounts between people they name, then sends a private link with the phone's share sheet (Messages, WhatsApp, email…). The link opens a page on nestiy.com showing that transaction, each person's share and its receipt photo, with no sign-in. The user can turn sharing off at any time, which ends the link. Shared groups work the same way inside the app: the group holds its members, and each expense chooses how it's split.

Carry forward (optional): in a budget group, the user can bring last month's leftover (or overspend) into this month as a transaction, by hand or automatically on the day the budget resets.

Notifications (over-budget alerts and new bank transactions) are created on the device; there is no push server. There are no ads in the app and no tracking: the app does not use Apple's advertising identifier and shows no tracking prompt. It includes Firebase Analytics (without the advertising identifier, ad personalisation off) only to count app installs for our Google Ads measurement; this is not linked to the user's identity and is declared in App Privacy and in our Privacy Policy.
```

### 5i. Version Release

Choose **"Manually release this version"**, so you pick the launch day after approval.

Then **Add for Review** (top right) → **Submit to App Review**.

---

## Step 6. Export compliance

Nothing to answer: `ITSAppUsesNonExemptEncryption` is `NO` in the app.

---

## Step 7. What App Review checks, and how My Wallet meets it

| Guideline | How My Wallet meets it |
| --- | --- |
| 2.1 App completeness | Demo account with sample data; all links open; no placeholder content |
| 2.3.3 Screenshots | Real app screens of the current version |
| 3.1.1 / 3.1.3(f) Payments | A free companion app to nestiy.com: nothing is sold in the app, and no prices, plans, memberships, purchase buttons, links or calls to action to buy. The limit notice only says which limit was reached |
| 4.2 Minimum functionality | Native budgets, graph, calendar, notifications, bank email alerts |
| 4.8 Login services | Sign in with Apple next to Google and email |
| 5.1.1(v) Account deletion | Settings → Delete Account deletes the account and its data |
| 5.1.1 Purpose strings | Camera and Photos texts say they're for bill or receipt photos; notifications are asked for only when the first alert is due |
| 5.1.1 Privacy policy | nestiy.com/privacy-policy.html, section 16 My Wallet (iPhone app) |

---

## Step 8. After you submit

### If App Review writes back

Answer in App Store Connect → the app → **App Review** (the message thread). Review is paused until
you reply.
- **2.1 "We were unable to sign in"**: check the demo account works and Sign in with Apple is set
  (`apple_client_ids`). Reply "Resolved" with the account details again.
- **3.1.1 / 3.1.3 (payments)**: reply that My Wallet is a free companion app to nestiy.com
  (3.1.3(f)): it contains no purchases and no calls to action to buy, and the limit notice only
  says which limit was reached.
- **5.1.1 about the bank email alerts**: reply with the bank-email paragraph from the notes (the
  feature is optional and off by default; the app password is stored encrypted only so the user's
  own devices can check their inbox; only the found transactions' amount, date, sender and a short
  extract are kept with the account, as the Privacy Policy section 16 and App Privacy say).
- **5.1.2 about sharing**: reply with the sharing paragraph from the notes (the user chooses the
  people and sends the link themselves; the link shows only that one transaction; turning sharing
  off ends it).
- Anything else: paste their message to me and I'll draft the reply and any fix.

### If review is slow (more than 2–3 days in "Waiting for Review")

1. Look for an unanswered message from Apple on each app's **App Review** page, and in your email
   (the Apple Account that owns the developer account).
2. Check **Business → Agreements** for anything pending.
3. If nothing is waiting on you, ask for an expedited review:
   https://developer.apple.com/contact/app-store/?topic=expedite (one app at a time; use it
   sparingly).

---

## Making the screenshots again (after the app changes)

```bash
cd test && flutter test store_screenshots_test.dart --update-goldens --dart-define=STORE_SHOTS=../store/raw && cd ..
python3 store/frame.py
```

`store/raw/` has the same screens without captions.
