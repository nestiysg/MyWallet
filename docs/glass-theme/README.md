# Glass theme (benchmark)

The **Glass theme** is the Nestiy app look the owner finalised in My Wallet (7 December 2026,
iPhone build 38: "all good as expected"). It's the reference for the other Nestiy apps: when a team adopts it, match these values
and behaviours exactly. The code lives in My Wallet (`nestiysg/mywallet`, branch
`claude/my-wallet-updates`); file paths below are in that repo.

![Glass theme: Home, Expenses, a group, Add expense (light), Home (dark)](overview.png)

## Idea

Plain glass tiles whose thickness is in a light rim (no shadows), on a quiet background. No vivid colours in the background: colour
only where it means something (glossy green for the chosen thing and main buttons, status colours,
chart lines). Two moving pieces: a floating frosted tab bar and frosted choice bars whose highlight
springs to the choice and follows a finger drag.

The Nestiy brand rules still apply: the official logo stays where the logo goes, and each app keeps
its own artwork, and the character is always called **Nestiy** in anything people see.

## Colours

| Token | Light | Dark |
| --- | --- | --- |
| Page background | `#F4F7F5` | `#141A18` |
| Background glow (top left, radial) | `#D9EFE2` | `#2F5A43` at 45% |
| Background glow (right, radial) | `#E6EEE9` | `#34403A` at 30% |
| Glass tile fill (one plain colour) | `#FBFCFB` | `#282E2B` |
| Glass rim (1.6 px, top → bottom, stops 0 / 0.25 / 0.7 / 1: brightest at the top, fainter down the sides, lighter again at the bottom) | white 100% → 95% → 85% → 100%, plus a fine `#1E5032` 8% line just outside | `#E8F0EA` at 34% → 14% → 8% → 16% |
| Inner highlight (1.2 px, 2 px inside the rim, fading out by 22% of the height) | white 90% → 0 | `#E8F0EA` 16% → 0 |
| Shadows | none (owner): the rim alone gives the thickness; only the selected green keeps its glow |
| Inset square (pictures) | white 85%, white edge | `#353C38`, edge `#454C48` |
| Row inside a card (transactions) | white 80% | `#272D2A` |
| Text field fill | white 88% | `#242A27` |
| Bar track | `#E3E8E5` | `#3D4341` |
| Status green (chips, bars) | `#2E9B57` | `#5EE08A` |
| Selected gloss (gradient, top-left → bottom-right) | `#6FD08B` → `#2F8F4E` | same |
| Green glow under the selected gloss | `#2F8F4E` at 45%, blur 14, y 4 | same |
| Within-budget bar | `#38BDF8` → `#4ADE80` | same |
| Warning / over | orange `warningAccentStrong`, red `accentColor` | same |

Font: Manrope (Medium 500, SemiBold 600, Bold 700, ExtraBold 800).

## Components

| Component | Spec | Code |
| --- | --- | --- |
| **Glass card** | One plain fill colour, the rim and the inner highlight above, no shadow. The thickness is all in the rim (`GlassRim`, a `BoxBorder` whose dimensions are zero, so it takes no layout room). Radius 22 for tiles and Home cards, 24 for the chart card, 20 for day cards, 16 for bars and the budget card. No blur (costs nothing). | `AppTheme.glass(radius:)` in `lib/theme/app_theme.dart` |
| **Background** | Page colour plus the two soft radial glows; behind every screen. Paint the page colour as its own layer first (a `BoxDecoration` ignores `color` once it has a `gradient`, so over a transparent page the glows would sit on black). | `lib/shared/widgets/glass_background.dart` |
| **Tab bar** | Floating pill, 64 high, radius 32, 16 from the sides, above the home indicator. Real blur (sigma 18). Light: white 85% → 62%; dark: white 16% → 7%; the glass rim (`GlassRim`); no shadow. The highlight (light: green 16%; dark: black 38%) springs to the tab (420 ms, easeOutBack) and follows a finger drag; letting go opens that tab. The active icon grows 12%. Content scrolls behind it (`extendBody`). | `lib/shared/widgets/glass_tab_bar.dart` |
| **Choice bar** (Weekly / Monthly / Yearly / All) | Frosted glass, radius 16, height 38, blur 14 (light: white 90% → 65%; dark: `#2D332F` → `#252B28` at 94%), the glass rim on top (foreground), no shadow. Highlight is the selected gloss with the green glow, white bold text; it springs to the choice and follows a drag. | `lib/shared/widgets/glass_segmented.dart` |
| **Date strip** ("‹ December 2026 ›") | Its own glass bar, radius 16, green arrows. On Home the choice bar and date strip are separate tiles above the chart card. | `finance_period_nav_strip.dart`, `finance_summary_period_nav_strip.dart` |
| **Group tile** | Glass card, radius 22, fixed height 96, padding 12. Left: picture in an inset square (radius 18). Right: name (16, ExtraBold, one line) with the lock at the right end of that line; status chip (12 Bold, tinted fill, 35% tinted edge, never cut short); a full-width 6 px bar. | `lib/modules/finance/widgets/finance_groups_section.dart` |
| **Progress bar** | 6 px, round ends, track colour above, fill fades from 60% to 100% of the status colour (or the within-budget gradient). | `lib/shared/widgets/glass_progress.dart` |
| **Transaction list** | Each day: a plain label + "Spent …" pill, then the day's rows together in one glass card with the rim (radius 20, thin dividers between rows, no shadow). The image box is an inset square showing the bill photo, else the quick label's picture. | `finance_items_list_page.dart` (`_GlassDayCard`), `finance_item_row.dart` |
| **Budget card** (inside a group) | Keeps its status colour (green / orange / red tint) with the glass rim instead of a border; same height as the carry-forward card above it. | `finance_budget_banner.dart` |
| **Search** | Glass pill, radius 18. | `finance_item_search_field.dart` |
| **Buttons** | Main actions and the + button: the selected gloss with the green glow. Secondary: outlined. | `custom_button.dart`, `carry_forward_card.dart` |
| **Chart** | Lines sit straight on the glass card (no panel), fine grid, gradient lines with glow. | `lib/shared/widgets/chart_style.dart` |
| **Forms and other pages** | Glass background; fields and cards use the glass fill. Bottom sheets and dialogs stay solid. | `custom_textfield.dart` and the pages |

## Rules

- No vivid background colours. Glows stay faint.
- Glass cards don't blur (cheap to draw); only the tab bar and choice bars blur.
- No shadows on tiles, cards or bars; the rim alone gives the thickness. Only the selected green
  (pills, main buttons, the + button) keeps its glow.
- Tiles are one plain colour; never a gradient or bright band inside the tile.
- Edges are drawn with `GlassRim` (zero dimensions), never a `Border` on a fixed-size tile (a border
  adds layout room and makes fixed tiles overflow).
- Draw glass on a `Container`/`DecoratedBox`, not an `Ink` (an `Ink` paints on the page's Material,
  under the glass background, and disappears).
- Status text is never cut short; extras beside it give way.
- Same-role cards are the same height (for example, the carry-forward and budget cards).
- Test both themes, and check fixed-height tiles for overflow (My Wallet renders its screens in CI:
  Tests workflow with `shots: true` → branch `app-screens`).

## Screens

| Home (light) | Expenses | A group | Add expense | Home (dark) |
| --- | --- | --- | --- | --- |
| ![](01-home.png) | ![](02-expenses.png) | ![](03-group.png) | ![](04-add-expense.png) | ![](08-dark.png) |
