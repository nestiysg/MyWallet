# My Wallet by Nestiy: Google Play guide

The Android version works like the iPhone one: GitHub builds the app and uploads it straight to
Google Play's **Internal testing** track, Android's TestFlight. Testers get it from the Play Store
within minutes, with no review. Each upload still needs your OK, just like TestFlight: tell me
"Release Play test", or run **Android Play** from GitHub's Actions tab.

Package name (like the bundle ID): **`com.nestiy.mywallet`**. It can never change once uploaded.

| What | iPhone | Android |
| --- | --- | --- |
| Testers | TestFlight | Play Console → Testing → **Internal testing** (up to 100 testers by email) |
| Upload | `ios-testflight.yml` | `android-play.yml` (workflow "Android Play") |
| Signing | Apple certificate + profile | Upload key (`my-wallet-upload.jks`); Google signs the app for users |
| Upload login | App Store Connect API key | Google Cloud **service account** (JSON key) |
| Store answers | `store/APP_STORE_LISTING.md` | this file |
| Images | `store/appstore/iphone*/` | `store/appstore/android/`, `store/play/` |

---

## Step 1. Google Play developer account (once, about 1–2 days)

1. Go to https://play.google.com/console/signup and sign in with the Google account that should
   own the app (e.g. nestiysg@gmail.com).
2. Choose **Organisation** if Nestiy is a registered business (needs a D-U-N-S number; free from
   Dun & Bradstreet, takes a few days), or **Yourself** (personal).
   - **Important:** a *personal* account opened after Nov 2023 must run a **closed test with at least
     12 testers for 14 days in a row** before it may publish to Production. Organisation accounts
     don't have this rule. Internal testing works right away either way.
3. Pay the one-time **US$25** fee and verify your identity (ID card, and for organisations the
   business documents). Google emails you when it's verified.

## Step 2. Create the app in Play Console

Play Console → **Create app**:

| Field | Answer |
| --- | --- |
| App name | `My Wallet by Nestiy` |
| Default language | English (United Kingdom) or English (United States) |
| App or game | App |
| Free or paid | Free |
| Declarations | tick both (Developer Programme Policies, US export laws) |

## Step 3. Add the upload key to GitHub (once)

I made the upload key for you: **`my-wallet-upload.jks`** and **`PLAY_SECRETS.txt`** (sent in the
chat). Keep both somewhere safe and private (a password manager); never put them in the repo.

GitHub → `nestiysg/MyWallet` → **Settings → Secrets and variables → Actions → New repository
secret**, and add the four from `PLAY_SECRETS.txt`:

- `PLAY_UPLOAD_KEYSTORE_BASE64`
- `PLAY_KEYSTORE_PASSWORD`
- `PLAY_KEY_ALIAS` (`upload`)
- `PLAY_KEY_PASSWORD`

(If you ever lose the upload key, Google can reset it from Play Console → Setup → App signing;
users aren't affected, because Google holds the real signing key.)

## Step 4. The first upload, by hand (once)

Google needs the very first build uploaded in the website before the automatic uploads can work.

1. GitHub → **Actions → Android Play → Run workflow** (branch `claude/my-wallet-updates`; leave
   track `internal`). Or tell me "Build the first Android version" and I'll start it.
2. When it finishes (about 10 minutes), open the run and download **my-wallet-aab-N** under
   *Artifacts*. Unzip it: you get `app-release.aab`.
3. Play Console → My Wallet → **Testing → Internal testing → Create new release**.
4. "App integrity": choose **Use Google-generated key** (Play App Signing) → Continue.
5. Upload `app-release.aab`. Release name: `1.0.1`. Release notes: paste the "What's new" text below.
6. **Next → Save → Start rollout to Internal testing.**

## Step 5. Add your testers

1. Internal testing → **Testers** tab → **Create email list**, e.g. "Nestiy testers", and add each
   tester's Google (Gmail) address. Save.
2. Copy the **opt-in link** ("How testers join your test") and send it to them.
3. Each tester opens the link **on their Android phone**, taps **Accept**, then **Download it on
   Google Play**. Updates come through the Play Store like any app.

## Step 6. Let GitHub upload by itself (once)

So that every later build goes straight to testers (like TestFlight):

1. Go to https://console.cloud.google.com, make a project (e.g. "nestiy-play") or use an existing one.
2. **APIs & Services → Library →** search **Google Play Android Developer API → Enable**.
3. **IAM & Admin → Service accounts → Create service account**: name `github-play-upload` →
   Create → skip the roles → Done.
4. Open it → **Keys → Add key → Create new key → JSON**. A `.json` file downloads.
5. Play Console (the account level, not the app) → **Users and permissions → Invite new user** →
   paste the service account's email (`github-play-upload@….iam.gserviceaccount.com`) →
   **App permissions → Add app → My Wallet** → tick **Release apps to testing tracks** (and
   *View app information*) → Invite user.
6. GitHub → Secrets → new secret **`PLAY_SERVICE_ACCOUNT_JSON`** = the whole text of the `.json` file.

From now on, "Release Play test" (or Actions → Android Play → Run workflow) builds the app and puts
it on Internal testing for your testers automatically.

---

## Step 7. Store listing (Grow → Store presence → Main store listing)

| Field | Answer |
| --- | --- |
| App name (30) | `My Wallet by Nestiy` |
| Short description (80) | `Budgets, cash flow and bills split with friends. Your nestiy.com wallet.` |
| App icon (512 × 512) | `store/play/app-icon-512.png` |
| Feature graphic (1024 × 500) | `store/play/feature-graphic-1024x500.png` |
| Phone screenshots (2–8) | `store/appstore/android/01-home.png` … (choose 8 of the 9; suggested 01, 02, 03, 04, 05, 07, 08, 09) |
| Tablet screenshots | none (the app is made for phones) |
| Video | none |

**Full description (4000)**: use the same text as the App Store description
(`store/APP_STORE_LISTING.md`, step 5c), with these two changes:
- "Sign in with Apple, Google or email" → **"Sign in with your Nestiy account (email)"**
  (Google sign-in on Android comes in a later update; Apple sign-in is iPhone only).
- "Your budgets sync with nestiy.com and the My Grocery app" stays as it is.

**Store settings** (Store presence → Store settings):
- App category: **Finance**. Tags: Budget, Personal finance, Expense tracker.
- Email: `hello@nestiy.com`. Website: `https://www.nestiy.com`. Phone: leave empty.

**What's new (release notes):**
```
Welcome to My Wallet on Android! See where your money goes with budgets that warn you early, colourful cash flow charts, bills split with friends by link, and Owe / Owed lists. Your nestiy.com account works here too.
```

## Step 8. App content (Policy → App content) — the answers

| Section | Answer |
| --- | --- |
| Privacy policy | `https://www.nestiy.com/privacy-policy.html` |
| Ads | **No**, my app does not contain ads |
| App access | **All or some functionality is restricted** → add instructions: name "Demo account", the demo email and password (same as App Store review, `appreview@nestiy.com`), note: "Sign in with email on the first screen." |
| Content rating | Start questionnaire → category **All other app types** → violence, sexuality, language, controlled substances, gambling: **No** to all → "Does the app allow users to interact or exchange content?" **Yes** (shared groups and shared expense links between people the user chooses) → "Does the app share the user's current location?" **No** → digital purchases: **No**. Result: Everyone / PEGI 3 (or similar). |
| Target audience | **18 and over** (only). Not designed for children. |
| News app | No |
| COVID-19 contact tracing | No |
| Data safety | see Step 9 |
| Government app | No |
| Financial features | choose the option for **personal finance management / budgeting** (wording varies; it is not banking, lending, payments, trading or crypto). If none fits, "My app doesn't provide any financial features" plus a note: "Budget and expense tracker; no payments, loans or money transfers." |
| Health | My app does not have any health features |
| Advertising ID | No (the app doesn't use it) |

## Step 9. Data safety (Policy → App content → Data safety)

- Does your app collect or share any of the required user data types? **Yes**
- Is all of the user data collected by your app encrypted in transit? **Yes**
- Which account creation methods? **Username and password** (and "OAuth" if asked: none on Android yet)
- Can users request that their data is deleted? **Yes**: in the app (Settings → Delete Account) and
  `https://www.nestiy.com` (Delete URL: `https://www.nestiy.com/privacy-policy.html`, section 8)

Data types, for **each**: *Collected* ✔, *Shared* ✘, *Processed ephemerally* ✘, *Required or
optional* as below, *Purposes*: **App functionality** and **Account management** only.

| Category | Data type | Required? | What it is |
| --- | --- | --- | --- |
| Personal info | Name | Required | the account's display name |
| Personal info | Email address | Required | sign-in email |
| Personal info | User IDs | Required | Nestiy account ID |
| Financial info | Other financial info | Required | budgets, income targets, transactions |
| Photos and videos | Photos | Optional | bill / receipt photos the user attaches |
| Messages | Emails | Optional | bank alert emails' amount, date, sender and a short extract, for transactions found but not yet added (Bank email alerts) |
| App info and performance | — | — | not collected |
| Other | Other user-generated content | Optional | notes, names of people a transaction is shared with, the app's settings (incl. the bank-email app password, stored encrypted) |

*Shared* stays **No**: Google says data a user chooses to send to others (a shared link, a shared
group) is not "sharing" with third parties. No ads, no analytics, no tracking SDKs.

## Step 10. Going public (Production)

- **Organisation account:** Testing → Internal testing → the release → **Promote release →
  Production**, fill any missing App content items, **Send for review**. Google's first review takes
  1–7 days.
- **Personal account:** first a **Closed testing** track (Testing → Closed testing → create track,
  promote the internal release there) with **at least 12 testers opted in for 14 days**; then Play
  Console shows "Apply for production" on the Dashboard; answer the short questions about the test
  and send it.
- Payments: like on the App Store, the app sells nothing and has no buy links (it's the companion of
  nestiy.com), so Google Play Billing isn't needed. Keep it that way.

## Notes for Android

- **Sign-in on Android:** email and password. Google sign-in stays hidden until set up (it needs an
  Android OAuth client for `com.nestiy.mywallet` in the website's Google Cloud project
  (599386397163, next to the iOS client) with the **SHA-1 of the Play app signing key** (and the
  upload key), from Play Console → Test and release → App integrity → App signing; then I turn on
  `GOOGLE_ANDROID_READY`). Android, like iPhone, asks nestiy.com which web client to address. Sign in with Apple is
  iPhone only.
- Shared group invitations (`mywallet://shared/join?code=`) open the app on Android too.
- Version numbers: the version name follows `pubspec.yaml` (now 1.0.1); the build number is
  1000 + the workflow's run number, so it always goes up.
- **Making the images again** (after the app changes):
  ```
  flutter test test/store_screenshots_test.dart --update-goldens --dart-define=STORE_SHOTS=../store/raw
  python3 store/frame.py        # store/appstore/{iphone,iphone-large,android}/
  ```
