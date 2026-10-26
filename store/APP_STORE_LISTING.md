# My Wallet by Nestiy: App Store submission

Everything to paste or choose in App Store Connect, in the order the pages ask for it.
Bundle ID `com.nestiy.mywallet`, version 1.0.0. Use the newest TestFlight build.

## Before you submit (checklist)

- [ ] **nestiy.com is on website v78** (free-plan limits, App Store subscriptions, Terms of Use
      5.1 on auto-renewing subscriptions). v77 has the Privacy Policy's My Wallet section, v76 the
      home graph, v75 "Never" budgets.
- [ ] **Nestiy Pro subscriptions are set up** in App Store Connect (section 2a) and the
      **Paid Apps agreement** is active (Business → Agreements; it already is if Smart Office sells Pro).
- [ ] **Server notifications:** App Information → App Store Server Notifications → Production and
      Sandbox URL `https://www.nestiy.com/api/billing.php?action=apple_notify`, Version 2.
- [ ] **Sign in with Apple works**: `com.nestiy.mywallet` is in `apple_client_ids` in the
      website's `api/config.php`. Try it once on the TestFlight build.
- [ ] **Demo account for App Review** (see "App Review Information"): a nestiy.com account with a
      few groups and transactions, so the reviewer sees real screens. Sign in to it once on the
      TestFlight build to check.
- [ ] Choose the newest TestFlight build on the version page (Build → +).

## 1. App Information (left menu → General → App Information)

| Field | Value |
| --- | --- |
| Name (30 max) | `My Wallet by Nestiy` |
| Subtitle (30 max) | `Budgets, spending & cashflow` |
| Primary category | Finance |
| Secondary category | Productivity |
| Content rights | "No, it does not contain, show, or access third-party content" |
| Age rating | 4+ (answers in section 4) |

## 2. Pricing and Availability

- Price: **Free** (USD 0), with in-app purchases (the Nestiy Pro subscriptions below).
- Availability: all countries and regions (or only those you want).
- iPhone and iPad apps on Apple silicon Macs: your choice. "Make available" is fine.

## 2a. Nestiy Pro subscriptions (left menu → Monetization → Subscriptions)

Pro belongs to the Nestiy account: bought in My Wallet, it is Pro on nestiy.com and in every Nestiy
app. What Free and Pro include is set on nestiy.com (Admin → Plans & pricing: "Wallet recurring",
"Wallet / day", "Wallet auto / month"; blank = no limit). Today: Free has 1 recurring expense and
1 recurring income, 5 transactions a day and 10 automatic (bank email) transactions a month; Pro
has no limits.

1. **Create a subscription group:** Reference name `Nestiy Pro`. Localization (English):
   Subscription group display name `Nestiy Pro`, App name display: "Use App Name".
2. **Create two subscriptions** in the group:

| Field | Monthly | Yearly |
| --- | --- | --- |
| Reference name | `Nestiy Pro Monthly` | `Nestiy Pro Yearly` |
| Product ID (must match exactly) | `com.nestiy.mywallet.pro.monthly` | `com.nestiy.mywallet.pro.yearly` |
| Subscription duration | 1 month | 1 year |
| Price | your choice (nestiy.com sells Pro at SGD 9.90 a month) | your choice (nestiy.com: SGD 99 a year) |
| Display name (35 max) | `Nestiy Pro Monthly` | `Nestiy Pro Yearly` |
| Description (55 max) | `No limits in My Wallet and every Nestiy app` | `No limits in My Wallet and every Nestiy app` |
| Family Sharing | Off | Off |
| Review screenshot | `store/review/nestiy-pro-iphone.png` | the same |
| Review notes | see below | see below |

   Put the yearly one at **level 1** and the monthly at **level 2** (higher level = more), so a
   change between them is an upgrade or downgrade, not a second subscription.
3. Availability: all countries. No free trial or offer codes needed.
4. **The first subscriptions go to review with the app version**: on the version page, under
   "In-App Purchases and Subscriptions", add both before you submit.

Subscription review notes (paste for each):

> Nestiy Pro removes My Wallet's free limits (1 recurring expense and 1 recurring income, 5 transactions a day, 10 automatic transactions from bank emails a month). It is sold in the app at Settings → Go Nestiy Pro, and the limit message shows "See Nestiy Pro". Pro belongs to the Nestiy account, so it also applies on nestiy.com and in our other apps. To test: sign in with the demo account, open Settings → Go Nestiy Pro, choose Monthly or Yearly and tap Subscribe.

To test before review: TestFlight builds buy with the sandbox (no charge); renewals come every few
minutes there.

## 3. App Privacy (left menu → App Privacy)

- **Privacy Policy URL:** `https://www.nestiy.com/privacy-policy.html` (section 16 is My Wallet, website v77)
- **Do you or your third-party partners collect data from this app?** Yes

Choose these data types. For **every** one, the answers are the same:
*Used for:* **App Functionality** only. *Linked to the user's identity:* **Yes**. *Used for tracking:* **No**.

| Category | Data type | Why |
| --- | --- | --- |
| Contact Info | Name | The account's display name |
| Contact Info | Email Address | The account's sign-in email |
| Financial Info | Other Financial Info | Budgets, income targets and the transactions the user adds |
| User Content | Photos or Videos | Bill or receipt photos the user attaches |
| User Content | Other User Content | Notes on transactions |
| Identifiers | User ID | The Nestiy account ID |
| Purchases | Purchase History | Nestiy Pro subscriptions (from Apple: product, dates, transaction number), kept with the account to give it Pro |

Do **not** choose: Location, Contacts, Browsing/Search History, Health, Usage Data,
Diagnostics, Device ID, Advertising Data, or Emails or Text Messages. The bank email alerts read
the user's email **on the device only**: nothing from the inbox is sent to Nestiy except a
transaction the user chooses to add (already counted under Financial Info), and the email
password stays in the device's keychain. Apple's definition of "collect" is sending data off the
device, so the inbox is not collected.

**Tracking:** No (no ads, no tracking SDKs, no data brokers).

## 4. Age Rating (App Information → Age Rating → Edit)

Answer **None** / **No** to everything:

| Question | Answer |
| --- | --- |
| Parental controls, age assurance | No |
| Unrestricted web access | No (in-app pages are only nestiy.com's About, Privacy Policy and Support) |
| User-generated content shared with others | No (each user's data is private) |
| Messaging or chat | No |
| Advertising | No |
| Violence, sexual content, profanity, horror, drugs, alcohol, tobacco | None |
| Medical or wellness topics | No |
| Gambling, simulated gambling, contests, loot boxes | None / No |

Result: **4+**.

## 5. Version page (1.0 Prepare for Submission)

### Promotional text (170 max)

See where your money goes. Budgets that warn you early, a clear cashflow graph, and bank alert emails turned into transactions, ready for you to check.

### Description (4000 max)

My Wallet helps you keep your spending on track, with Nestiy, your friendly helper, by your side.

BUDGETS THAT WARN YOU EARLY
• Make a group for each kind of spending, like Groceries, Dining out or Transport, with a budget that resets every day, week, month or year, or never
• A warning sign when you've used 90% of a budget, and an alert when you go over
• Recurring bills and transactions you add ahead are counted, so you see what's coming
• Look at a week, a month, a year or everything, and step back or ahead in time

SEE WHERE YOUR MONEY GOES
• A clear graph of your income, spending and cashflow for the period you choose
• Every day's spending totalled, with what's still to come shown ahead
• Hide all amounts with one tap when others are around

ADD A SPEND IN SECONDS
• Tap the + on Expenses or Income, choose a group from its icon and pick a quick note like Dining, Drinks, Groceries or Transport
• Repeat bills and salary automatically every week, month or year
• Attach a photo of the bill or receipt

BANK ALERTS, ADDED FOR YOU (OPTIONAL)
• Turn on Bank email alerts and My Wallet reads your bank's transaction alert emails on your phone
• Each transaction waits in Automatic Transactions for you to check and add to a group
• Your email password stays in your phone's keychain and is never sent to us

INCOME TOO
• Track salary, side jobs and other income against your targets

NESTIY PRO (OPTIONAL)
• My Wallet is free to use. Nestiy Pro removes the free limits: unlimited transactions, recurring bills and income, and bank alert transactions
• Pro comes with your Nestiy account, so it's Pro on nestiy.com and in every Nestiy app too
• Monthly or yearly subscription, charged to your Apple Account. It renews automatically unless you turn off auto-renew at least 24 hours before the period ends; manage or cancel it in your Apple Account settings

ONE ACCOUNT, EVERYWHERE
• Sign in with Apple or email
• Your budgets sync with nestiy.com and the My Grocery app
• Light and dark themes
• No ads, no tracking

Terms of Use: https://www.nestiy.com/terms.html
Apple's standard EULA: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://www.nestiy.com/privacy-policy.html

Questions or ideas? Write to hello@nestiy.com. We'd love to hear from you.

### Keywords (100 max, comma separated, no spaces after commas)

budget,expense,spending,money,tracker,finance,cashflow,income,bills,savings,planner,receipt,bank

### URLs and copyright

| Field | Value |
| --- | --- |
| Support URL | `https://www.nestiy.com` |
| Marketing URL (optional) | `https://www.nestiy.com` |
| Copyright | `2026 Nestiy` |

### What's New

Leave empty for version 1.0.0.

### Screenshots

Upload in order, 01 to 08. Made from the real app screens with sample data.

| Tab in App Store Connect | Folder | Size | |
| --- | --- | --- | --- |
| iPhone 6.9" (or "iPhone with Dynamic Island, large") | `store/appstore/iphone-large/` | 1320 × 2868 | required |
| iPhone 6.3" (or "iPhone with Dynamic Island, medium") | `store/appstore/iphone/` | 1206 × 2622 | optional (App Store Connect can scale the 6.9" ones) |
| iPad 13" | `store/appstore/ipad/` | 2064 × 2752 | required, because the app runs on iPad |
| Apple Watch, Apple TV, Vision Pro | — | — | not needed |

| # | Caption |
| --- | --- |
| 01 | See where your money goes |
| 02 | Budgets that warn you early |
| 03 | Daily totals, at a glance |
| 04 | Add a spend in seconds |
| 05 | Bank alerts, added for you |
| 06 | Track every income |
| 07 | Week, month, year or all |
| 08 | Light and dark themes |

To make them again after the app changes:

```bash
flutter test test/store_screenshots_test.dart --update-goldens --dart-define=STORE_SHOTS=../store/raw
python3 store/frame.py
```

`store/raw/` has the same screens without captions. The App Store icon comes from the build
(the wallet artwork); `store/appstore/app-icon-1024.png` is a copy if a form asks for it.

### General App Information (on the version page)

- App icon: from the build.
- Version: `1.0.0`
- Copyright: `2026 Nestiy`
- Routing app coverage file: none.

### App Review Information

- **Sign-in required:** Yes
- **User name / Password:** the demo account (create it on nestiy.com, add 4–6 groups and a few
  transactions, e.g. Groceries, Dining out, Transport, Salary). Use an address you can keep,
  such as `appreview@nestiy.com`.
- **Contact information:** your first and last name, phone number and email.
- **Notes** (paste):

> My Wallet is the budgets and spending app for nestiy.com. Accounts are shared with the website and our My Grocery app; the demo account above has sample groups and transactions.
> Sign in with Apple and email sign-in are on the sign-in screen. To delete an account: Settings → Delete Account.
> Bank email alerts (Settings → Bank email alerts) are optional and off by default. If the user turns them on, the app connects to the user's own email account over IMAP directly from the device, using an app password the user creates with their email provider (e.g. Gmail). It reads only emails from bank addresses the user lists, never changes or deletes emails, and shows each transaction in "Automatic transactions" on Home for the user to check and add. The email password is stored only in the device keychain and is never sent to our servers; email content is not sent to our servers either. Testing this needs a real mailbox with bank alerts, so the screenshots show it with sample data.
> Notifications (over-budget alerts and new bank transactions) are created on the device; there is no push server. There are no ads and no tracking.
> Nestiy Pro is an optional auto-renewing subscription (monthly or yearly) in Settings → Go Nestiy Pro. It removes the free plan's limits and belongs to the Nestiy account, so it also applies on nestiy.com and in our other apps. The demo account is on the free plan. The Pro page shows the price, period, auto-renewal terms, Restore purchases, Manage subscription, Terms of Use (nestiy.com/terms.html, section 5.1), Apple's EULA and the Privacy Policy.

- **Attachment:** none needed.

### Version Release

Your choice: "Manually release this version" lets you pick the day; "Automatically release"
publishes as soon as it's approved.

## 6. Export compliance

Nothing to answer: `ITSAppUsesNonExemptEncryption` is `NO` in the app (it only uses the
standard HTTPS and TLS built into iOS), so App Store Connect doesn't ask.

## 7. Things App Review often checks (all done)

| Guideline | How My Wallet meets it |
| --- | --- |
| 4.8 Sign in with Apple | Offered next to email sign-in (Google is hidden until its setup is done) |
| 5.1.1(v) Account deletion | Settings → Delete Account deletes the account and its data |
| 5.1.1 Purpose strings | Camera and Photos texts say they're for bill or receipt photos |
| 5.1.1 Privacy policy | nestiy.com/privacy-policy.html, section 16 My Wallet (website v77) |
| 2.1 Complete app | Demo account with sample data in the review notes |
| 2.3.3 Screenshots | Real app screens, current version |
| 3.1.1 In-App Purchase | Pro is sold only with In-App Purchase in the app; no links to buy elsewhere. Restore purchases is on the Pro page |
| 3.1.2 Subscriptions | The Pro page shows each subscription's name, length and price, the auto-renewal terms, and links to the Terms of Use, Apple's EULA and the Privacy Policy; the description has them too |
| 4.2 Minimum functionality | Native budgets, graph, notifications, bank email alerts |
