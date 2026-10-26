# My Wallet by Nestiy: App Store submission (with Nestiy Pro subscriptions)

Everything to set up, paste or choose in App Store Connect (https://appstoreconnect.apple.com), in
order. Bundle ID `com.nestiy.mywallet`, version 1.0.0. Use the newest TestFlight build (10 or later).

Files you upload (all in this repo, folder `store/`):

| What | File(s) |
| --- | --- |
| App screenshots, iPhone 6.9" | `store/appstore/iphone-large/01-home.png` … `09-pro.png` (1320 × 2868) |
| App screenshots, iPhone 6.3" (optional) | `store/appstore/iphone/01-home.png` … `09-pro.png` (1206 × 2622) |
| App screenshots, iPad 13" | `store/appstore/ipad/01-home.png` … `09-pro.png` (2064 × 2752) |
| Subscription review screenshot | `store/review/nestiy-pro-iphone.png` (the same one for both subscriptions) |
| App icon (only if a form asks) | `store/appstore/app-icon-1024.png` |

The screenshots show the Pro prices, S$9.98 a month and S$99.98 a year. The app always shows the
real App Store price in the buyer's own currency.

---

## Step 0. Before you start (checklist)

- [ ] **Website v78 is live on nestiy.com** (the zip from the website team is uploaded). It has
      the free-plan limits, the App Store subscriptions and Terms of Use section 5.1. Check:
      https://www.nestiy.com/terms.html shows "5.1 Nestiy Pro subscriptions in the My Wallet app".
- [ ] **Live `api/config.php`:** `com.nestiy.mywallet` is in `apple_client_ids` (Sign in with
      Apple). Change only that line.
- [ ] **Paid Apps agreement is active:** App Store Connect → Business → Agreements. "Paid Apps"
      must say Active, with bank and tax info filled in. If Smart Office already sells Pro, it is.
- [ ] **Demo account for App Review:** make a normal (not admin) nestiy.com account that you
      keep, e.g. `appreview@nestiy.com`, with a strong password. Add 4–6 groups and a few
      transactions (Groceries, Dining out, Transport, Bills, Salary). Keep it on the **free plan**,
      so the reviewer can see the limits and buy Pro. Sign in to it once on TestFlight to check.
- [ ] **Sign-ins work on TestFlight:** email, Sign in with Apple and Sign in with Google.
- [ ] **Subscriptions tested in the sandbox** (after step 3; see step 3e).

---

## Step 1. App Information (left menu → General → App Information)

| Field | Value |
| --- | --- |
| Name (30 max) | `My Wallet by Nestiy` |
| Subtitle (30 max) | `Budgets, spending & cashflow` |
| Primary category | Finance |
| Secondary category | Productivity |
| Content rights | "No, it does not contain, show, or access third-party content" |
| Age rating | 4+ (answers in step 5) |

On the same page, scroll to **App Store Server Notifications**:

| Field | Value |
| --- | --- |
| Production Server URL | `https://www.nestiy.com/api/billing.php?action=apple_notify` |
| Sandbox Server URL | `https://www.nestiy.com/api/billing.php?action=apple_notify` |
| Version | **Version 2 Notifications** |

These let nestiy.com know about renewals, cancellations and refunds, so Pro starts and ends on time.

---

## Step 2. Pricing and Availability (left menu → Monetization → Pricing and Availability)

- Price: **Free** (USD 0). The app is free; Pro is the in-app subscription.
- Availability: all countries and regions (or only those you want).
- iPhone and iPad apps on Apple silicon Macs: "Make available" is fine.

---

## Step 3. Nestiy Pro subscriptions (left menu → Monetization → Subscriptions)

What Pro gives: My Wallet's free plan has 1 recurring expense and 1 recurring income, 5
transactions a day and 10 automatic (bank email) transactions a month; Pro has no limits. Pro
belongs to the Nestiy account, so it also works on nestiy.com and in every Nestiy app. You can
change the limits any time on nestiy.com: Admin → Plans & pricing (blank = no limit).

### 3a. Create the subscription group

1. Subscription Groups → **+** (Create).
2. Reference name: `Nestiy Pro`
3. In the group → **Localization** → **+** → English (U.S.) (add English (U.K.) or others the same way if you like):

| Field | Value |
| --- | --- |
| Subscription Group Display Name | `Nestiy Pro` |
| App Name Display Options | Use App Name |

### 3b. Create the two subscriptions (in the group → Subscriptions → **+**)

| Field | Monthly | Yearly |
| --- | --- | --- |
| Reference name | `Nestiy Pro Monthly` | `Nestiy Pro Yearly` |
| Product ID (**must match exactly**, can't be changed later) | `com.nestiy.mywallet.pro.monthly` | `com.nestiy.mywallet.pro.yearly` |

Then open each one and fill in:

| Field | Monthly | Yearly |
| --- | --- | --- |
| Subscription Duration | 1 Month | 1 Year |
| Availability | All countries or regions | All countries or regions |
| Subscription Prices → Add price | Country **Singapore**, **SGD 9.98**; let Apple fill the other countries | Country **Singapore**, **SGD 99.98** (about 2 months free); let Apple fill the other countries |
| Family Sharing | Leave off | Leave off |
| Tax Category | Leave the default ("Match to parent app") | the same |
| Localization → English: Display Name (35 max) | `Nestiy Pro Monthly` | `Nestiy Pro Yearly` |
| Localization → English: Description (55 max) | `No limits in My Wallet and every Nestiy app` | `No limits in My Wallet and every Nestiy app` |
| Image (optional, promotional, 1024 × 1024) | Leave empty | Leave empty |
| Review Information → Screenshot | `store/review/nestiy-pro-iphone.png` | `store/review/nestiy-pro-iphone.png` |
| Review Information → Review Notes | paste the text below | paste the text below |

Review Notes for both subscriptions:

> Nestiy Pro removes My Wallet's free limits (1 recurring expense and 1 recurring income, 5 transactions a day, and 10 automatic transactions from bank emails a month). It is sold in the app at Settings → Go Nestiy Pro, and when a free limit is reached the app shows a message with "See Nestiy Pro". Pro belongs to the user's Nestiy account, so it also applies on nestiy.com and in our other apps. To test: sign in with the demo account in the App Review Information, open Settings → Go Nestiy Pro, choose Monthly or Yearly and tap Subscribe. Restore purchases and Manage subscription are on the same page.

### 3c. Subscription levels (in the group → "Subscription levels" / drag order)

Put **Yearly at level 1** (top) and **Monthly at level 2**. Then switching between them is an
upgrade or downgrade of one subscription, never two subscriptions at once.

### 3d. No offers needed

No free trial, introductory offer, promo offer or offer codes. You can add them later.

Each subscription should now say **"Ready to Submit"**. If it says "Missing Metadata", one of the
fields above is empty (usually the screenshot, the localization or the price).

### 3e. Test in the sandbox before you submit (5 minutes)

1. App Store Connect → Users and Access → **Sandbox** → Test Accounts → **+**: make a sandbox
   Apple Account (any new email address, e.g. `nestiy.sandbox1@gmail.com`; it never gets charged).
2. On your iPhone: Settings → App Store → scroll down → **Sandbox Account** → sign in with it.
3. Open My Wallet from **TestFlight**, sign in with a free test Nestiy account, Settings → Go
   Nestiy Pro. The real prices should show. Tap Subscribe and confirm.
4. You should see "Thank you! Nestiy Pro is on your account." Settings now shows your Pro plan,
   and nestiy.com shows Pro for the same account.
5. In the sandbox a month renews every 5 minutes (up to 12 times), so you can watch renewals.
   To stop: iPhone Settings → App Store → Sandbox Account → Manage → cancel.

If the prices don't show: the subscriptions aren't "Ready to Submit" yet, the Paid Apps agreement
isn't active, or the Product IDs don't match exactly. New products can take up to an hour to appear.

---

## Step 4. App Privacy (left menu → App Privacy)

- **Privacy Policy URL:** `https://www.nestiy.com/privacy-policy.html` (section 16 is My Wallet)
- **Do you or your third-party partners collect data from this app?** Yes

Choose these data types. For **every** one, the answers are the same:
*Used for:* **App Functionality** only. *Linked to the user's identity:* **Yes**. *Used for tracking:* **No**.

| Category | Data type | Why |
| --- | --- | --- |
| Contact Info | Name | The account's display name |
| Contact Info | Email Address | The account's sign-in email (also from Apple or Google sign-in) |
| Financial Info | Other Financial Info | Budgets, income targets and the transactions the user adds |
| Purchases | Purchase History | Nestiy Pro subscriptions (from Apple: product, dates, transaction number), kept with the account to give it Pro |
| User Content | Photos or Videos | Bill or receipt photos the user attaches |
| User Content | Other User Content | Notes on transactions |
| Identifiers | User ID | The Nestiy account ID |

Do **not** choose: Location, Contacts, Browsing/Search History, Health, Usage Data,
Diagnostics, Device ID, Advertising Data, Payment Info, or Emails or Text Messages.
- Payment Info: card details go to Apple only; Nestiy never sees them.
- Emails: the bank email alerts read the user's email **on the device only**. Nothing from the
  inbox is sent to Nestiy except a transaction the user chooses to add (already under Financial
  Info), and the email password stays in the device's keychain. Apple's "collect" means sending
  data off the device, so the inbox is not collected.

**Tracking:** No (no ads, no tracking SDKs, no data brokers). Then **Publish**.

---

## Step 5. Age Rating (App Information → Age Rating → Edit)

Answer **None** / **No** to everything:

| Question | Answer |
| --- | --- |
| Parental controls, age assurance | No |
| Unrestricted web access | No (in-app pages are only nestiy.com's About, Terms, Privacy Policy and Support, and Apple's EULA) |
| User-generated content shared with others | No (each user's data is private) |
| Messaging or chat | No |
| Advertising | No |
| Violence, sexual content, profanity, horror, drugs, alcohol, tobacco | None |
| Medical or wellness topics | No |
| Gambling, simulated gambling, contests, loot boxes | None / No |

Result: **4+**. (Subscriptions don't change the age rating.)

---

## Step 6. Version page (left menu → iOS App → 1.0 Prepare for Submission)

### 6a. Screenshots

Upload in order, **01 to 09** (drag them in; App Store Connect keeps the file order).

| Tab in App Store Connect | Folder | Size | |
| --- | --- | --- | --- |
| iPhone 6.9" (or "iPhone with Dynamic Island, large") | `store/appstore/iphone-large/` | 1320 × 2868 | required |
| iPhone 6.3" | `store/appstore/iphone/` | 1206 × 2622 | optional (App Store Connect scales the 6.9" ones) |
| iPad 13" | `store/appstore/ipad/` | 2064 × 2752 | required, because the app runs on iPad |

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
| 09 | No limits with Nestiy Pro |

No App Preview video needed.

### 6b. Promotional text (170 max)

```
See where your money goes. Budgets that warn you early, a clear cashflow graph, and bank alert emails turned into transactions, ready for you to check.
```

### 6c. Description (4000 max)

```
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
• Sign in with Apple, Google or email
• Your budgets sync with nestiy.com and the My Grocery app
• Light and dark themes
• No ads, no tracking

Terms of Use: https://www.nestiy.com/terms.html
Apple's standard EULA: https://www.apple.com/legal/internet-services/itunes/dev/stdeula/
Privacy Policy: https://www.nestiy.com/privacy-policy.html

Questions or ideas? Write to hello@nestiy.com. We'd love to hear from you.
```

### 6d. Keywords (100 max, comma separated, no spaces after commas)

```
budget,expense,spending,money,tracker,finance,cashflow,income,bills,savings,planner,receipt,bank
```

### 6e. URLs and copyright

| Field | Value |
| --- | --- |
| Support URL | `https://www.nestiy.com` |
| Marketing URL (optional) | `https://www.nestiy.com` |
| Copyright | `2026 Nestiy` |

### 6f. Build

Build → **+** → choose the newest TestFlight build (10 or later). If it asks about encryption,
it won't: `ITSAppUsesNonExemptEncryption` is NO in the app (only the standard HTTPS built into iOS).

### 6g. In-App Purchases and Subscriptions (on the version page, below Build)

Click **+** (or "Select In-App Purchases or Subscriptions") and tick **both** `Nestiy Pro
Monthly` and `Nestiy Pro Yearly`. **This is required**: the first subscriptions are reviewed
together with the app version. If this section is missing, the subscriptions aren't "Ready to
Submit" yet (step 3).

### 6h. General App Information

- App icon: from the build.
- Version: `1.0.0`
- Copyright: `2026 Nestiy`
- Routing app coverage file: none.

### 6i. App Review Information

| Field | Value |
| --- | --- |
| Sign-in required | **Yes** |
| User name | the demo account email (step 0), e.g. `appreview@nestiy.com` |
| Password | its password |
| Contact: first and last name, phone, email | yours |
| Attachment | none needed |

**Notes** (paste):

```
My Wallet is the budgets and spending app for nestiy.com. Accounts are shared with the website and our My Grocery app; the demo account above has sample groups and transactions and is on the free plan.

Sign-in: email, Sign in with Apple and Sign in with Google are on the sign-in screen. To delete an account: Settings → Delete Account.

Nestiy Pro (auto-renewing subscription, monthly or yearly): Settings → Go Nestiy Pro. It removes the free plan's limits (1 recurring expense and 1 recurring income, 5 transactions a day, 10 automatic transactions from bank emails a month). When a limit is reached the app explains it and offers "See Nestiy Pro". The Pro page shows each subscription's length and price, the auto-renewal terms, Restore purchases, Manage subscription, and links to our Terms of Use (nestiy.com/terms.html, section 5.1), Apple's standard EULA and our Privacy Policy. Pro belongs to the user's Nestiy account, so it also applies on nestiy.com and in our other apps. Purchases are verified on our server with Apple's signed transactions.

Bank email alerts (Settings → Bank email alerts) are optional and off by default. If the user turns them on, the app connects to the user's own email account over IMAP directly from the device, using an app password the user creates with their email provider (e.g. Gmail). It reads only emails from bank addresses the user lists, never changes or deletes emails, and shows each transaction in "Automatic transactions" on Home for the user to check and add. The email password is stored only in the device keychain and is never sent to our servers; email content is not sent to our servers either. Testing this needs a real mailbox with bank alerts, so the screenshots show it with sample data.

Notifications (over-budget alerts and new bank transactions) are created on the device; there is no push server. There are no ads and no tracking.
```

### 6j. Version Release

"Manually release this version" lets you pick the day; "Automatically release" publishes as
soon as it's approved.

Then **Add for Review** (top right) → **Submit to App Review**. Check the summary lists the app
version **and** both subscriptions.

---

## Step 7. Export compliance

Nothing to answer: `ITSAppUsesNonExemptEncryption` is `NO` in the app, so App Store Connect
doesn't ask.

---

## Step 8. What App Review checks, and how My Wallet meets it

| Guideline | How My Wallet meets it |
| --- | --- |
| 2.1 App completeness | Demo account with sample data; subscriptions submitted with the version and working in the sandbox |
| 2.3.3 Screenshots | Real app screens of the current version |
| 3.1.1 In-App Purchase | Pro is sold only with In-App Purchase in the app; no links or buttons to buy elsewhere. Restore purchases is on the Pro page |
| 3.1.2 Subscriptions | The Pro page shows each subscription's name, length and price, the auto-renewal terms, and links to the Terms of Use, Apple's EULA and the Privacy Policy; the description has them too. Pro gives ongoing value (no limits) and the free app works without it |
| 4.8 Login services | Sign in with Apple next to Google and email |
| 5.1.1(v) Account deletion | Settings → Delete Account deletes the account and its data |
| 5.1.1 Purpose strings | Camera and Photos texts say they're for bill or receipt photos |
| 5.1.1 Privacy policy | nestiy.com/privacy-policy.html, section 16 My Wallet, covers subscriptions |
| 4.2 Minimum functionality | Native budgets, graph, notifications, bank email alerts |

### If App Review writes back

- **"We were unable to find the in-app purchases"** or **"the products did not load"**: the
  Paid Apps agreement isn't active, or the subscriptions weren't added to the version (6g).
  Fix it and reply "Resolved" in App Store Connect → App Review.
- **3.1.2 "missing information about the subscription"**: reply that the Pro page (Settings → Go
  Nestiy Pro) shows the title, length, price, renewal terms, Terms of Use and EULA links, and
  attach `store/review/nestiy-pro-iphone.png`.
- **"Purchase did not unlock"**: check website v78 is live (Step 0) and that nestiy.com is up.
  Send me the message and I'll look.
- Anything else: paste their message to me and I'll draft the reply and any fix.

---

## Making the screenshots again (after the app changes)

```bash
cd test && flutter test store_screenshots_test.dart --update-goldens --dart-define=STORE_SHOTS=../store/raw && cd ..
mv store/raw/iphone-large/review-pro.png store/review/nestiy-pro-iphone.png
mv store/raw/ipad/review-pro.png store/review/nestiy-pro-ipad.png
rm store/raw/iphone/review-pro.png
python3 store/frame.py
```

`store/raw/` has the same screens without captions.
