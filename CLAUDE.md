# My Wallet (Nestiy)

**My Wallet** is the Nestiy budgets and spending app (`com.nestiy.mywallet`), split out of the Nestiy
app, which is now **My Grocery** (`nestiysg/nestiymainapp`, `com.nestiy.app`). Both apps sign in with
the same nestiy.com accounts and read the same data through the website's PHP API
(`api/finance.php`, `api/photos.php`, `api/auth.php`; the website repo is `nestiysg/WebSite`).

- Flutter + GetX. Tabs: Home (Nestiy greeting, cashflow graph and totals), Expenses and Income
  (that type's finance groups and transactions), Settings. No Firebase except, on iPhone only, Firebase
  Analytics without the advertising ID (owner, Dec 2026), so Google Ads can count installs from the
  automatic `first_open` (`lib/app/install_analytics.dart`; the build uses Swift Package Manager,
  so `FIREBASE_ANALYTICS_WITHOUT_ADID=true` in ios-testflight.yml picks FirebaseAnalyticsCore, plus
  `$FirebaseAnalyticsWithoutAdIdSupport` in ios/Podfile for CocoaPods; firebase_core 4.x / analytics 12.x
  because 5.x's Firebase 13 clashes with google_sign_in_ios's app-check 11, no ad personalisation or screen tracking in Info.plist, deactivated on Android, where the AD_ID and AdServices permissions are removed in the manifest
  (Play Console says no advertising ID);
  ios/Runner/GoogleService-Info.plist from Firebase project nestiy-6a9d7, in the Runner target). No own events, no
  push, no other Firebase parts, no old-account hand-off. App Privacy: Usage Data → Product
  Interaction (Analytics, Third-Party Advertising; not linked, not tracking). Over-budget notifications are local (BudgetAlertService).
- Transactions have a direction (website v92): an expense is "− Spent" by default and can be
  "+ Cash in"; income is "+ Received" or "− Deducted". The reverse is sent as `direction: reverse`
  and stored as a negative amount (`money_direction.dart`).
- Quick labels above a transaction's info (Dining, Groceries… / Salary…) are the user's own:
  "Add" chip makes one (name + icon from `assets/finance_categories`), "Edit labels" removes,
  reorders or resets them (QuickLabelsService, `quick_labels_sheet.dart`). Saved with the account
  (finance.php `labels` / `labels_save`, website v94) and cached on the phone; with an older website
  they stay on the phone and are sent once it has v94. A transaction without a bill photo shows its
  label's picture in its image box (the note starts with the label, `QuickLabelsService.labelOf`).
- Share one transaction (outside shared groups): "Share with others" on the add/edit page (or the
  Share button on a transaction row) picks the people and how this transaction alone is split
  (equally, by %, exact amounts). Saving makes a link (finance.php `item_share`, website v99,
  nestiy.com/wallet-share.html, no account needed) sent with the phone's share sheet, with the bill
  photo as the receipt (`lib/modules/expense_share/`). Names used are offered next time. Only the
  user's own share counts in their totals, graph and day totals (website v102 `my_amount`,
  `linkShare` on items); the add/edit page shows "Your share" under the amount (MyShareBox).
- Owe / Owed (Expenses / Income tab header, `lib/modules/owed/`, finance.php `owed`, website v102):
  what the user owes (shared groups' settle-up) and is owed (shared groups + link shares not yet
  marked paid, `item_share_paid`), each person, amount and total. The keyboard is closed before
  saving/sharing and when returning to a list (iOS kept it open on the search box).
- Settings are kept with the account (CloudSettingsService, finance.php `settings`, website v99):
  every key in `CloudSettingsService.synced` (bank email alerts incl. found transactions, theme,
  tips, switches, share names) plus the inbox's app password (encrypted on nestiy.com). Each
  setting's newest change wins; sign-out clears the phone, never the account. Add a setting to
  `synced` when it should follow the user to another phone.
- Group tiles (Expenses/Income tabs) are all the same height: the group's picture fills the tile
  with equal space above and below, the name is one line, no type/budget line.
- Carry forward (owner, Dec 2026, `CarryForwardService`, `carry_forward_card.dart`): at the top of
  an expense group whose budget resets weekly/monthly/yearly (not shared, not closed), last cycle's
  balance (budget − spent, its own carry transaction included, so it chains; left over or over),
  named by month ("November balance"), with two same-size buttons stacked on the right ("Add to
  Dec" green like the + button / "Undo" / "✓ Added", and "Auto: Off/On"). The card is the same size
  as the budget card below it (test/carry_forward_card_test.dart). Carrying forward adds a
  **transaction** (owner): a leftover as "+ Cash in", an overspend as a spend, note "Carried forward
  from November"; by hand dated the day it's added, automatically dated the day the budget reset
  (done when the app starts, when groups load and when the group opens). The budget cap never
  changes. Whether a cycle was carried is found from that transaction (finance.php notes search by
  prefix), so every phone agrees; Undo deletes it. Auto groups: `finance_carry_forward_auto`, kept
  with the account. The card shows only on the latest period viewed by the group's own cycle (a
  monthly budget under Monthly, this month; not Yearly, not earlier months).
  A past month viewed by the group's own cycle still shows its own remaining, plus "↪ Dec" beside the
  status chip on its tile (the chip is never cut short) (FinanceGroupSummary.carriedOut) and "SGD 1.48 left over, carried to December"
  under the group page's budget card, found from the carry transaction in the next cycle.
- Groups can be closed (lock button on the card): shown grey, no budget alarms, hidden from new
  transactions; the "closed" chip above the groups shows/hides them (`finance_show_closed_groups`).
- Shared groups (website v92, `lib/modules/shared_groups/`, finance.php `shared_*`): the group only
  holds its members (no split method of its own); the owner invites people with a 7-day code shared through the phone's share sheet (link
  nestiy.com/wallet-join.html → `mywallet://shared/join?code=`; or the Join button on the
  Expenses/Income tab). Each transaction says who paid and how it's split (equally, by %, exact
  amounts); the group page shows everyone's paid/share/balance and who pays whom (Settle up records
  a payment). No recurring transactions or bill photos in shared groups. Members are told about new
  transactions by email (nestiy.com) and by a local notification when the app opens or comes back
  (SharedGroupsService, `shared_activity`); real push would need Firebase. Totals on Home and the
  tabs count only the user's own share.
- Budgets: an over-budget alarm (red, Attention card, notification) only for a real budget gone
  over; a period shorter than the budget (a monthly budget viewed by week) is a "virtual" share
  that only shows a warning sign, as does 90% of a budget used.
- The home graph uses finance.php action "daily" (website v76; an older website: one summary
  request per day or month) plus the recurring transactions still to come (dashed). Income,
  expenses and cashflow are running totals; cashflow is income so far less expenses so far (owner,
  Nov 2026: future income is not counted ahead, so it can dip below zero before payday).
- **Glass theme** (the finalised look, benchmark for all Nestiy apps: `docs/glass-theme/README.md`).
  Glassy look (owner, Dec 2026, calm version of the approved mockup; dark theme in the mockup's
  colours: page #141A18, tiles #2D332F → #252B28, bar tracks #3D4341; on Home the period bars are
  their own tiles above the chart's card): `AppTheme.glass()` cards (soft
  sheen, 1 px outline drawn as a shadow so it takes no layout room, soft shadow; no blur), glossy
  green selected period pills (`AppTheme.selectedGloss`), a floating frosted tab bar like WhatsApp's
  (`GlassTabBar`: real blur, content scrolls behind it via `extendBody`, a highlight that springs to
  the chosen tab and follows a drag along the bar); the Weekly/Monthly/Yearly/All bars are the same
  frosted glass with the glossy green highlight sliding and following a drag (`GlassSegmented`), `GlassBackground`
  (faint green-grey glow, no vivid colours) behind Home tabs and the group page, transactions in a
  glass card per day with the rim (`_GlassDayCard`); the budget card inside a group has the rim too, picture squares, tinted chips and `GlassProgress` bars on tiles,
  glass search pill; the chart sits straight on the glass card (no panel).
- Every chart uses `lib/shared/widgets/chart_style.dart` (owner's reference, Nov 2026): a fine grid on the glass card (the white/navy panel was
  dropped for the glassy look, Dec 2026), smooth monotone curves with a colour gradient along them and a glow, gradient fills,
  glowing ring markers; income sky blue → green, expenses orange → pink, cashflow violet → magenta
  (`AppTheme.chart*` are the end colours, for dots and swatches). Use it for any new graph.
- Bank email alerts (Settings → Bank email alerts, `lib/modules/bank_mail/`): the app logs in to
  the user's own inbox over IMAP (enough_mail) from the phone when it opens or comes back to the
  front, reads only emails from the bank addresses/domains the user listed, and parks each
  transaction in Automatic Transactions (Home) for review. The settings, the found transactions and
  the email app password (phone keychain + encrypted on nestiy.com) are kept with the account, so
  another phone gets them; sign-out clears only the phone. Notifications only when the app opens
  (no server push).
- Membership (owner's decision, Oct 2026): **no in-app purchases and no talk of Pro, free plans,
  prices or buying anywhere in the app.** Account limits (1 recurring expense + 1 recurring income,
  5 transactions a day, 10 bank-email transactions a month; nestiy.com Admin → Plans & pricing) are
  enforced by finance.php (402 `plan_limit`). Only then does the app show a notice
  (`lib/modules/membership/membership_notice.dart`) saying which limit was reached, plus the plain-text line
  "Manage your account at nestiy.com" (owner, Dec 2026, same in all Nestiy apps): not a link, no
  buy/upgrade/membership/plan words (App Review 3.1.1/3.1.3).
  Memberships are bought only on nestiy.com. The app is the mobile companion of nestiy.com.
- App Store: `store/APP_STORE_LISTING.md` has every App Store Connect answer. Screenshots are the
  real screens with sample data (`test/store_screenshots_test.dart` → `store/raw/`), framed with
  captions and Nestiy by `store/frame.py` → `store/appstore/{iphone,iphone-large}/`. The app is iPhone-only
  (`TARGETED_DEVICE_FAMILY = 1`; owner's choice for App Review, Oct 2026).
- The app identifies itself to nestiy.com as `X-Nestiy-Client: nestiy-app` (an existing app client),
  so nestiy.com needs no code change. Apple sign-in needs `com.nestiy.mywallet` added to
  `apple_client_ids` in the website's `api/config.php`.
- Google sign-in: on iPhone the iOS OAuth client `599386397163-cr3gjp9b…` (website's Google Cloud
  project, as Smart Office) with the website's client ID from auth.php `config` as server client;
  set in `lib/app/config.dart` and `GIDClientID` + URL scheme in Info.plist. On Android (Dec 2026)
  the Android OAuth client is in the Firebase project nestiy-6a9d7 (Google Cloud 482392428890,
  My Grocery's; Play app signing + upload key SHA-1s on its com.nestiy.mywallet Android app), so the
  server client is that project's web client `482392428890-n358j9…` (nestiy.com accepts it,
  `google_app_client_ids`); a different project gives Google error 10. `GOOGLE_ANDROID_READY`
  defaults to true; Google's error code shows in the message (`googleErrorText`).
- Google Play (Nov 2026, `store/PLAY_STORE_GUIDE.md`): `.github/workflows/android-play.yml`
  ("Android Play", run from Actions or a play-* tag, only with the owner's approval each time) builds
  the AAB signed with the upload key (secrets PLAY_UPLOAD_KEYSTORE_BASE64, PLAY_KEYSTORE_PASSWORD,
  PLAY_KEY_ALIAS, PLAY_KEY_PASSWORD; `android/key.properties` written at build time, never committed)
  and uploads it to the Internal testing track with PLAY_SERVICE_ACCOUNT_JSON (without it the AAB is
  only an artifact; the first upload is by hand). versionCode = 1000 + run number. Play images:
  `store/appstore/android/` (1080 × 2160, Android status bar), `store/play/` (icon, feature graphic).
- `.github/workflows/tests.yml` runs `flutter analyze` and `flutter test` on every push (no build,
  no upload).
- Uploads to TestFlight only with the owner's approval each time (the workflow runs from the Actions
  tab or a testflight-* tag, never on push). Secrets: same Apple certificate and App Store Connect
  key as My Grocery, plus an App Store profile for `com.nestiy.mywallet`.

# Nestiy brand

## Character: Nestiy

All Nestiy products share one character, **Nestiy**: a glowing, egg-shaped peach body wearing a
matte salmon-coral house-roof hat with a blue chimney pipe, with dot eyes, a smile, rosy cheeks,
small arm nubs, stubby legs and iridescent butterfly wings on both sides. The brand guide and the
official design (`brand/NESTIY_CHARACTER.md`, `brand/nestiy-turnaround.jpg`) live in the website
repo.

**Never replace the official Nestiy logo** (the green house with the leaf, `assets/logo*.png` and
`assets/images/logo.svg`) with the character. App icons, splash screens, sign-in screens, headers and
other places for the logo keep it as it is; the character goes alongside it.

**Exception, My Wallet app icon (owner's request, Oct 2026):** the launcher icon is the owner's own
artwork (a green wallet with cash, a card and coins, `assets/icon/source/app_icon_original.jpg`),
not the official logo. The splash screen and in-app logo places still use the official logo.

**Whenever you create or change graphics** (icons, splash screens, illustrations, empty states,
onboarding, store artwork), read the brand guide first and use Nestiy as described there.

**My Wallet uses Eggi (owner's choice, 21 Nov 2026; Green before):** the egg-shaped white robot
head with a black screen face and glowing cyan eyes, drawn as a cartoon sticker (`brand/eggi/` on
the `claude/eggi-character` branch, guide `brand/eggi/README.md`; same pose names as Fairy and
Green). Fairy and Green stay in the other products. The sign-in page shows only the logo (no
character). nestiy.com's My Wallet pages (wallet-join, wallet-share) follow the website's character.

In the app, Nestiy is in `assets/nestiy/<pose>.webp`: 512 px copies of the official Eggi images
(`brand/eggi/png/eggi-<pose>.png`); the App Store art uses 600 px copies in `store/nestiy/`. Show it through
`lib/shared/widgets/nestiy.dart`: `NestiyImage`, `NestiyTip` (closable guidance) and
`NestiyMessage` (empty, loading and error states). Add a pose by copying another official Eggi image;
don't redraw the character.
