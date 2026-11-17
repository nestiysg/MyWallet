# My Wallet (Nestiy)

**My Wallet** is the Nestiy budgets and spending app (`com.nestiy.mywallet`), split out of the Nestiy
app, which is now **My Grocery** (`nestiysg/nestiymainapp`, `com.nestiy.app`). Both apps sign in with
the same nestiy.com accounts and read the same data through the website's PHP API
(`api/finance.php`, `api/photos.php`, `api/auth.php`; the website repo is `nestiysg/WebSite`).

- Flutter + GetX. Screens: Home (Nestiy greeting + summary), Budgets (finance groups and
  transactions), Settings. No Firebase: there is no push and no old-account hand-off in this app.
- The app identifies itself to nestiy.com as `X-Nestiy-Client: nestiy-app` (an existing app client),
  so nestiy.com needs no code change. Apple sign-in needs `com.nestiy.mywallet` added to
  `apple_client_ids` in the website's `api/config.php`.
- Google sign-in is hidden until its OAuth clients exist (`lib/app/config.dart`:
  `GOOGLE_IOS_CLIENT_ID` and `GOOGLE_ANDROID_READY` dart-defines, plus the iOS URL scheme).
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

> **Green (November 2026):** Nestiy also has a character called **Green**, a glossy 3D white house robot with a green roof, a black screen face and glowing cyan eyes (`brand/green/`, see its README). Fairy and Green (and White, where added) all stay. Each product team chooses which one to use for future deployments; until this product's team decides, keep using the character it already shows. Never delete any character's files.

**Never replace the official Nestiy logo** (the green house with the leaf, `assets/logo*.png` and
`assets/images/logo.svg`) with the character. App icons, splash screens, sign-in screens, headers and
other places for the logo keep it as it is; the character goes alongside it. My Wallet's launcher
icon is the official logo until the owner provides app-specific artwork.

**Whenever you create or change graphics** (icons, splash screens, illustrations, empty states,
onboarding, store artwork), read the brand guide first and use Nestiy as described there.

In the app, Nestiy is in `assets/nestiy/<pose>.webp`: 512 px copies of the official 3D renders
(`brand/nestiy/3d/` in the website and Smart Office repos). Show it through
`lib/shared/widgets/nestiy.dart`: `NestiyImage`, `NestiyTip` (closable guidance) and
`NestiyMessage` (empty, loading and error states). Add a pose by copying another official render;
don't redraw the character.
