# Build plan

Every block is one run. End each run with `dart format --output=none --set-exit-if-changed`,
`flutter analyze --fatal-infos`, the relevant tests, and a **draft PR against `dev`**.
Never merge. Do not start the next block in the same run.

## Block 0 — Tokens and theme

Wire every value in `02-tokens.md` into the app's theme so it is reachable by name.
This block must not change a single pixel. The active app theme is currently
`PlaySpotColors`; add the target names and mapping without replacing visible values.
No component uses the new names yet.

**Guardrail:** if any screen changes visually, stop; the token wiring is wrong.

## Block 1 — Component library and gallery

Build the components from `04-components/mobile.md` in the existing `lib/` structure,
using the spec widget names. Map the current widgets listed at the top of that file
instead of duplicating behaviour. Reuse `AppButton`, `AppTextField`, `HomeSearchBar`,
`PlaySpotStatusPill`, `PlaySpotFilterPill`, `LoungeCard`, `SearchLoungeCard`,
`AppBottomSheet`, `AppDialog`, `AppStateView`, `StickyBottomBar`, `AppText`,
`PriceWidget`, `AppOtpField`, `LogoWidget`, `PlaySpotSurfaceCard` and `SectionHeader`
where they already represent the same behaviour.

Add a **component gallery** behind a debug flag. The gallery is not a product route.

## Block 2 — Auth and access

Splash, onboarding, sign-in, sign-up, verify OTP, complete profile, banned account,
maintenance and force update.

## Block 3 — Home and discovery

Home, search, lounge details, room details and reviews.

## Block 4 — Booking and payment

Booking, checkout, transfer sheet, booking pending, booking rejected and booking confirmed.

## Block 5 — Sessions and bookings

Active session and my bookings.

## Block 6 — Tournaments

Tournaments, tournament details, tournament match and tournament history.

## Block 7 — Wallet, rewards and profile

Profile, edit profile, favorites, redeem points, points history and my vouchers.

## Block 8 — Notifications, settings and legal

Notifications, notification settings, terms and help & support.

## Block 9 — State and accessibility pass

Review every state family in `05-screens/mobile-index.md` against the built screens:
Arabic RTL, English LTR, light, dark, loading, empty, error, offline, disabled,
permission-locked, keyboard focus and reduced motion. Fix only within the component
library; do not redesign a screen.

## Dashboard — not scheduled

The dashboard component set is handed off in `04-components/dashboard.md` and mapped in
`05-screens/dashboard-index.md`, but **no dashboard screen artboards exist**. Dashboard
screen build is blocked until those artboards exist and are approved. Do not turn the
component artboards into screen layouts by invention.

## Block acceptance

A block is accepted only when:

- the block's widgets or screens exist;
- they match the artboards in both locales and themes;
- they use only values from `02-tokens.md`;
- `flutter analyze --fatal-infos` and the relevant tests pass;
- the draft PR describes what changed and what did not.

A screen that needs a missing component adds the component to the library first, then
uses it. A missing token or a missing state stops the block and goes to
`08-open-questions.md`; it is not invented.
