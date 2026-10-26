# My Wallet by Nestiy: App Store submission

Everything to paste or choose in App Store Connect, in the order the pages ask for it.
Bundle ID `com.nestiy.mywallet`, version 1.0.0. Use the newest TestFlight build.

## Before you submit (checklist)

- [ ] **nestiy.com is on website v77** (Privacy Policy section 16 "My Wallet"). Apple checks that
      the privacy policy covers the app's data. v76 is needed for the home graph; v75 for "Never"
      budgets.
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

- Price: **Free** (USD 0). No in-app purchases.
- Availability: all countries and regions (or only those you want).
- iPhone and iPad apps on Apple silicon Macs: your choice. "Make available" is fine.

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

Do **not** choose: Location, Contacts, Browsing/Search History, Health, Purchases, Usage Data,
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

ONE ACCOUNT, EVERYWHERE
• Sign in with Apple or email
• Your budgets sync with nestiy.com and the My Grocery app
• Light and dark themes
• No ads, no tracking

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
> Notifications (over-budget alerts and new bank transactions) are created on the device; there is no push server. There are no ads, no tracking and no in-app purchases.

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
| 3.1 Payments | Free, no purchases, no links to buy elsewhere |
| 4.2 Minimum functionality | Native budgets, graph, notifications, bank email alerts |
