# Merged tokens

Source roles come from `design/styles.css` (mobile), `dashboard-board/tokens.md`
(dashboard), the hero-token additions in `mobile-components/tokens.md`, and the current
Flutter theme files. This is the single target list for Block 0.

**Scope key:** `SHARED` = both platforms; `MOBILE` = mobile only; `DASHBOARD` = dashboard
only. Disagreements are recorded again in `06-drift-and-decisions.md`; no winner is
chosen silently here.

## Colour

| Token | Light | Dark | Scope |
|---|---|---|---|
| `canvas` | `#F8F9FB` | `#0B0F17` | SHARED |
| `surface` | `#FFFFFF` | `#121826` | SHARED |
| `surface-subtle` / `surface-2` | `#F1F3F6` | `#1A2233` | SHARED |
| `surface-raised` / `surface-3` | `#FBFCFE` | `#202A3D` | SHARED |
| `border` | `#C0C9D6` | `#273244` | SHARED |
| `border-strong` | `#C0C9D6` | `#3A4A63` | MOBILE |
| `border-control` | `#868F9D` | `#626B7B` | SHARED |
| `ink` | `#111827` | `#F8FAFC` | SHARED |
| `ink-2` | `#5B6472` | `#94A3B8` | SHARED |
| `ink-muted` | `#9CA3AF` | `#64748B` | SHARED |
| `accent` | `#4338CA` | `#6265F1` | SHARED |
| `accent-press` | `#3730A3` | `#7C7FF5` | SHARED |
| `accent-soft` | `#EEF0FF` | `rgba(98,101,241,.16)` | SHARED |
| `accent-border` | `#C7CBF7` | `rgba(98,101,241,.48)` | SHARED |
| `on-accent` | `#FFFFFF` | `#FFFFFF` | SHARED |
| `success` | `#059669` | `#34D399` | SHARED |
| `success-soft` | `#ECFDF5` | `rgba(52,211,153,.12)` | SHARED |
| `warning` | `#D97706` | `#FBBF24` | SHARED |
| `warning-soft` | `#FFF7ED` | `rgba(251,191,36,.12)` | SHARED |
| `danger` | `#DC2626` | `#F87171` | SHARED |
| `danger-soft` | `#FEF2F2` | `rgba(248,113,113,.12)` | SHARED |
| `live` | `#111827` | `#080B12` | MOBILE |
| `scrim` (mobile) | `rgba(17,24,39,.44)` | `rgba(0,0,0,.62)` | MOBILE |
| `scrim` (dashboard) | `rgba(17,24,39,.46)` | `rgba(0,0,0,.62)` | DASHBOARD |
| `skeleton` | `linear-gradient(90deg,#F1F3F6,#E9ECF1,#F1F3F6)` | `linear-gradient(90deg,#1A2233,#223047,#1A2233)` | SHARED |
| `hero-indigo` | `linear-gradient(135deg,#312E81,#4338CA 55%,#6366F1)` | `linear-gradient(135deg,#1E1B4B,#312E81 55%,#4F46E5)` | MOBILE — hero only |
| `hero-gold` | `linear-gradient(90deg,#B45309,#F59E0B 55%,#FBBF24)` | `linear-gradient(90deg,#92400E,#D97706 55%,#FBBF24)` | MOBILE — hero only |
| `hero-stat` | `linear-gradient(135deg,#EEF2FF,#E0E7FF)` | `linear-gradient(135deg,#1E1B4B,#312E81)` | MOBILE — hero only |
| `hero-share` | `linear-gradient(135deg,#EEF2FF,#F5F3FF)` | `linear-gradient(135deg,#1E1B4B,#312E81)` | MOBILE — hero only |
| `hero-pattern` | `repeating-linear-gradient(135deg,rgba(67,56,202,.10) 0 1px,transparent 1px 8px)` | `repeating-linear-gradient(135deg,rgba(255,255,255,.10) 0 1px,transparent 1px 8px)` | MOBILE — hero only |
| `hero-border` | `#C7CBF7` | `rgba(98,101,241,.48)` | MOBILE — hero only |

The six hero tokens are the only decorative additions. They are used only on
`KazmoTierCard`, `KazmoRewardOption`, `KazmoTicketCard`, `KazmoLoungeCard`,
`KazmoTournamentCard`, `KazmoStatTile` and `KazmoShareCard`.

## Type

| Role | Size / line / weight | Scope |
|---|---|---|
| Display | 28 / 36 / 700 | SHARED |
| Heading | 20 / 28 / 700 | SHARED |
| Title / card | 16 / 22 / 600 | SHARED |
| Subtitle | 15 / 20 / 600 | DASHBOARD |
| Body | 14 / 20 / 400 | SHARED |
| Body strong | 14 / 20 / 600 | SHARED |
| Price | 18 / 24 / 700 | SHARED |
| Label | 13 / 16 / 600 | SHARED |
| Caption | 12 / 18 / 400 | SHARED |
| Overline | 11 / 14 / 600 | SHARED |
| Timer / points display | 28 / 36 / 700 | MOBILE |
| Wordmark | Orbitron 30; large 34 | SHARED |

Arabic line heights add 2 px and use 0 tracking. Tajawal is the UI face; Orbitron is the
wordmark only.

## Radius

| Radius | Use | Scope |
|---|---|---|
| `4` | badge, checkbox/radio | SHARED |
| `12` | button, input, banner | SHARED |
| `16` | card, table, nav surface | SHARED |
| `20` | dialog, sheet, drawer | SHARED |
| `24` | mobile hero bottom / sheet-adjacent surface | MOBILE |
| `999` | chip, pill, search, avatar | SHARED |

No other radius is part of the target set.

## Spacing

`4, 8, 12, 16, 24, 32, 48` are shared. `20` is used by mobile surfaces and is
**MOBILE ONLY** in this list. Dashboard adds `40` page gutter and `72` board-chrome
header; both are **DASHBOARD ONLY**.

## Platform component tokens

| Token | Mobile | Dashboard | Scope |
|---|---|---|---|
| Button height / radius | 48 / 12 | 48 / 12 | SHARED |
| Field height / radius | 56 / 12 | 56 / 12 | SHARED |
| Status chip height | 24 | 28 | split; see 06 |
| Dialog width | 320 | 390 standard / 470 money | split; see 06 |
| App bar / top bar | 56 | 64 | split; see 06 |
| Sheet / drawer | bottom sheet 90%, 20 top | drawer 480 / 640 | split; see 06 |
| Bottom-nav / side-nav | 64 | 260 / 80 | split; see 06 |
| Search height | 44 | 44 | SHARED |
| Toolbar control | — | 40 compact | DASHBOARD |
| Table row / dense / header / footer | — | 56 / 44 / 44 / 52 | DASHBOARD |
| Toast | full width, bottom 112 | max 520, bottom 24, stack 3 | split; see 06 |
| Toolbar / pager | — | 64 / 52 | DASHBOARD |
| Drawer header / footer | — | 64 / 72 | DASHBOARD |
| Nav item | 44 | 44 | SHARED |
| Avatar sizes | 32/36/44/58/62 | 28/32/40/48 | split; see 06 |
| Badge | 24 | 20 | split; see 06 |
| Hero cards | six hero tokens | — | MOBILE |

## Elevation

| Token | Light | Dark | Scope |
|---|---|---|---|
| `shadow-card` | `none` | `none` | SHARED |
| `shadow-nav` | `none` | `none` | MOBILE |
| `shadow-bar` | `0 -8px 24px rgba(17,24,39,.06)` | `none` | MOBILE |
| `shadow-dialog` | `0 24px 64px rgba(17,24,39,.22)` | `0 24px 64px rgba(0,0,0,.55)` | SHARED |
| `focus.ring` | `0 0 0 2px surface, 0 0 0 4px accent` | same | DASHBOARD |

There is no card shadow. Do not introduce a new shadow.

## Motion

| Token | Value | Scope |
|---|---|---|
| `skeleton.shimmer` | `1.4s linear infinite`, background-position `200%` | MOBILE |
| `transition` | `none` on the switch | MOBILE |
| `reduced-motion` | Not defined on the board; recorded as a gap | — |

## Current app theme snapshot — implementation baseline, not the target

The active app theme is `PlaySpotColors` in
`lib/art_core/theme/play_spot_theme.dart`; `app_theme.dart` builds both themes from it.
It currently differs from the approved board:

| Role | Current light | Current dark |
|---|---|---|
| canvas | `#E6E9F2` | `#07080D` |
| surface | `#FFFFFF` | `#11131D` |
| surfaceRaised | `#FFFFFF` | `#191C2B` |
| border | `#D2D7E5` | `#212536` |
| ink | `#11121A` | `#F5F6FA` |
| accent | `#4338CA` | `#6265F1` |
| success | `#047857` | `#10B981` |
| warning | `#AA4F09` | `#F59E0B` |
| danger | `#CD2121` | `#EF4444` |

The current app also has an older `AppColors` neon set (`#00D9FF` / `#A855F7`). The
target handoff does not use it. Block 0 must add the target names without changing a
pixel; replacing the current theme is a later, explicit mapping decision, not a silent
value substitution. Current widget names are listed at the top of
`04-components/mobile.md`.
