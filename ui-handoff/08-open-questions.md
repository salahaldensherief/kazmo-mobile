# Open questions and blockers

These are the things that cannot be built past without an owner answer or a missing
artefact. Do not invent a value, state or layout to get around them.

## Brand and product

1. **Canonical KAZMO lockup asset** — still outstanding. The reconstructed wordmark is the interim.
2. **Open-time hourly rate** — `open_time_hourly_rate` has no approved value. The UI must not invent a number.
3. **Published terms, privacy and FAQ copy** — still placeholders. Legal/Marketing must supply the published strings.
4. **Policy/FAQ authoring format** — no rich-text or Markdown editor exists in the component set; the screen pass must not invent one.

## Missing states / components

The full list is in `mobile-components/sheets/missing-states.md`. The open items are:

- `KazmoButton` — loading, hover, keyboard focus and a static pressed specimen.
- `KazmoCard` — selected and pressed states.
- `KazmoAppBar` — disabled and loading end actions.
- `KazmoStatusPill` — interactive hover/focus/disabled; static by role.
- `KazmoMoneyDisplay` — unknown amount and loading.
- `KazmoSkeleton` — profile-header and ticket-specific skeletons.
- `KazmoErrorState` — retrying/disabled retry and an inline reason.
- `KazmoEmptyState` — offline/no-action variants beyond the shown no-action.
- `KazmoChip` — hover and keyboard focus.
- `KazmoTextField` — focus, filled-helper and success states.
- `KazmoDialog` — submitting and inline error; extra code/QR block not isolated.
- `KazmoSheet` — full-height transfer and multi-step header.
- `KazmoListRow` — pressed, disabled and danger.
- `KazmoAvatar` — 36/58 inline sizes, photo fallback and group stack.
- `KazmoBrandLockup` — text-only and large-lockup states.
- `KazmoSegmentedControl` — disabled, focus and overflow.
- `KazmoTabs` — count, overflow and disabled.
- `KazmoSummaryRow` — editable and discount-with-strike.
- `KazmoFooterBar` — busy/disabled action and timer note.
- `KazmoBottomNavigation` — disabled and pressed.
- `KazmoToast` — warning/error tones and an action.
- `KazmoSearchField` — focus, typed/clear and filter-open.
- `KazmoLoungeCard` — image fallback and selected.
- `KazmoTierCard` — compact and loading.
- `KazmoStatTile` — loading and currency.
- `KazmoUploadBox` — the only multi-screen local component not generalised; it appears on Transfer sheet and Tournament payment.
- `KazmoShareCard` — first extraction miss; now local and covered, no open state.
- **Reduced motion** — the board defines `shimmer 1.4s linear infinite` but no reduced-motion rule.

## Dashboard screens

**No dashboard screen artboards exist.** The component set and 108 component artboards
are ready, and the 36 routes are mapped in `05-screens/dashboard-index.md`, but screen
layout must not be invented. Dashboard screen build is blocked until the screen artboards
exist and are approved.

## Resolved build decisions (approved 2026-12-13)

- **Token scaling:** Unscaled logical pixels for all new/updated KAZMO tokens and components (no ScreenUtil `.h`/`.w`/`.r`/`.sp`).
- **Typography:** `Tajawal` for both Arabic and English UI text; Arabic adds `+2 px` line-height with `0` tracking (no `×1.12` size scale or `400→500` weight bump). `Orbitron` is wordmark only.
- **Hero tokens:** The 6 `hero-*` tokens are frozen until hero artboards exist.
- **Motion:** PR #120 `AppMotionTokens` (`100/150/200 ms`, curves, and `1.4 s` shimmer gated by `MediaQuery.disableAnimationsOf(context)`) are approved.
- **Palette cutover:** `PlaySpotColors` repointed to `AppColorTokens` in Block 1A with zero card/button shadows.
- **Target branch:** All UI blocks open draft PRs against `ui/build`.

## Implementation mapping

The active app theme (`PlaySpotColors`) currently has a different canvas/surface palette
from the approved board, and an older neon `AppColors` set still exists. Block 0 must add
the target names without changing a pixel; replacing the current theme is an explicit
mapping decision, not a silent value substitution. Record any mapping that would change a
pixel before doing it.
