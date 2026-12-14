# KAZMO Design System Review & Build Plan

This review audits the mobile board (`design/`: 36 primary screens, 320 exported states), the handoff documents (`ui-handoff/00..08`), and Block 0 PR #120. It writes no code and proposes no redesign. It records every gap and contradiction, then breaks the mobile implementation into text-executable blocks for a weaker agent.

---

## 1. What the System Is

KAZMO is a calm, flat, bilingual (Arabic-first RTL, English LTR) transactional design system for gaming-lounge booking, live session management, loyalty rewards, and tournaments across a Flutter mobile app and an operations web dashboard.

It is deliberately trying to behave like trustworthy operational software rather than neon "gamer" branding. It replaces the legacy cyan/purple neon palette and shadowed cards with a cool off-white light canvas (`#F8F9FB`) and deep slate dark canvas (`#0B0F17`), crisp 1 px bordered surfaces (`#FFFFFF` / `#121826`), a single indigo action accent (`#4338CA` light / `#6265F1` dark), and restrained semantic tones (emerald, amber, crimson).

Three rules make it distinct:

1. **Zero-shadow flat hierarchy.** Cards and bottom navigation cast no shadows (`shadow-card: none`, `shadow-nav: none`). Depth comes from 1 px borders and surface stepping (`canvas` → `surface` → `surface-subtle`), with shadows reserved strictly for floating overlays (`shadow-dialog`) and the light-mode sticky footer (`shadow-bar`). A dark charcoal surface (`live`: `#111827` / `#080B12`) anchors high-attention live sessions, loyalty tier cards, and the light-mode active nav pill.
2. **Operational honesty as UI law.** Money uses server-supplied Western tabular numerals in LTR isolates; discounts always show both struck original and final figures; zero tax hides the tax row; unavailable booking durations stay visible as disabled chips with a reason; booking status and payment status are never merged; errors use Egyptian colloquial Arabic (`مش قادرين نجيب X`).
3. **One shared primitive core with explicit platform splits.** Both platforms share 48 px/12 r buttons, 56 px/12 r inputs, a 6-step radius scale, and Tajawal UI typography (Orbitron wordmark only), while splitting shell geometry cleanly (mobile bottom nav/sheets/320 dialogs vs. dashboard side nav/drawers/tables/390–470 dialogs).

---

## 2. What Is Strong

- **Flat bordered surface system (`KazmoCard`, `shadow-card: none`).** Relying on 1 px `border` against `canvas` instead of drop shadows scales cleanly to dark mode, prevents muddy elevation, and justifies removing all 59 legacy `cardShadow` / `accentButtonShadow` references in one pass.
- **Strict separation of booking state and payment state (`KazmoStatusPill` / `KazmoStatusChip`).** Rendering `قيد المراجعة` (`warning`), `غير مدفوع` (`neutral`), and `الدفع في الصالة` (`success`) as distinct pills on `my-bookings` prevents users from confusing a submitted cash/transfer request with a confirmed or paid booking.
- **Two-state manual transfer review (`booking-pending`, `booking-rejected`, `booking-confirmed`).** Withholding the QR code and booking reference until lounge approval, paired with a 3-step progress timeline (`done` / `current` or `rejected` / `locked`) and an explicit rejection-reason card, matches real manual-verification operations.
- **Honest pricing and availability (`KazmoMoneyDisplay`, `03-product-rules.md`).** Enforcing LTR-isolated Western tabular numerals (`.num`), struck original + discounted pairs (`.amount-pair`), conditional tax rows, and disabled-with-reason duration chips eliminates hidden pricing and silent slot disappearance.
- **Bilingual typography rules (`02-tokens.md`, `design/styles.css`).** Using `Tajawal` as the single UI family with Arabic `+2 px` line-height, `0` tracking, and `text-transform: none` on Arabic overlines—while isolating `Orbitron` to the wordmark and keeping `K` left of `AZMO` (`direction: ltr`) in both locales—avoids broken Arabic letter-spacing and awkward mirrored wordmarks.
- **Refusal to fake cross-platform parity (`06-drift-and-decisions.md` Section B).** Explicitly documenting per-platform shell differences (24 vs. 28 chips, 320 vs. 390/470 dialogs, 90% bottom sheets vs. 480/640 drawers, 64 bottom nav vs. 260/80 side nav) prevents cramped desktop tables or bloated mobile modals.
- **Additive Block 0 foundation (PR #120).** Landing all 110 named tokens in `lib/art_core/theme/` with zero visual diff gives every later block a clean, typed contract to migrate onto.

---

## 3. What Is Weak or Missing

### 3.1 Spec Claims That Do Not Exist on the Board

1. **Six hero tokens in `02-tokens.md` (`hero-indigo`, `hero-gold`, `hero-stat`, `hero-share`, `hero-pattern`, `hero-border`) are absent from `design/`.**
   - *Where:* `02-tokens.md` lines 40–49 claims these six tokens apply to `KazmoTierCard`, `KazmoRewardOption`, `KazmoTicketCard`, `KazmoLoungeCard`, `KazmoTournamentCard`, `KazmoStatTile`, and `KazmoShareCard`. None of the six tokens appear in `design/styles.css` or any of the 36 artboards: `tier-card` uses `var(--live)` with a radial indigo glow (`rgba(98,101,241,.45)`), `tournament-card`/`tournament-hero`/`scoreboard` use hardcoded `linear-gradient(135deg, #111827, #1E293B)` + `#FBBF24` + `#818CF8`, and `lounge-card`/`ticket-card`/`reward-option`/`share-card` use plain `var(--surface)` with `var(--border)`.
   - *Action:* Freeze hero token usage. Follow the actual `design/` artboard fills in Blocks 1C–7 unless the owner publishes approved artboards demonstrating the six hero tokens.
2. **Component index (`05-screens/mobile-index.md`) and component usage counts (`04-components/mobile.md`) misreport nine screens.**
   - *Where:*
     - `my-bookings`: index lists `SG` (Segmented) and `TK` (TicketCard); board (`screens-3.js:263,288`) renders `TB` (underline `.tabs`) and `.booking-card` with `.meta-grid`—no ticket card.
     - `terms`: index lists `TB` (Tabs); board (`screens-4.js:240`) renders `SG` (pill `.segmented`).
     - `tournament-details`: `04-components/mobile.md:268` claims `KazmoTabs`; board (`screens-5.js:54`) renders `.segmented`.
     - `notifications`: `04-components/mobile.md:254,268` claims both `KazmoSegmentedControl` and `KazmoTabs`; board (`screens-4.js:191-207`) renders neither.
     - `complete-profile`: index lists `AB` (AppBar); board (`screens-1.js:155`) renders `authTop()` (language chip + "New here?").
     - `room-details`: index lists `AB`; board (`screens-2.js:184`) renders a 210 px photo `.hero` with `darkBack()`.
     - `home`: index lists `AB`; board renders `.home-header` on default/offline and `AB` only on `error`.
     - `help-support`: index lists `SR` (SearchField); board (`screens-4.js:257-284`) has no search field—it has an issue-type select, textarea, contact rows, and FAQ accordion.
     - `booking-pending` & `booking-rejected`: index omits `FT` (FooterBar), though `screens-3.js:181-183` renders `.sticky-footer` on both.
   - *Action:* Use the exact screen structures from `design/js/screens-*.js` recorded in Section 5 of this document, not `mobile-index.md`.

### 3.2 Components on the Board That the 25-Component Spec Cannot Build

3. **`KazmoUploadBox` is used on 3 screens, not 2, and is still ungeneralised.**
   - *Where:* `04-components/mobile.md:393` and `08-open-questions.md:42` list 2 screens (`transfer-sheet`, `tournament-details` payment). `screens-5.js:98,105` also uses `.upload-box` twice on `tournament-match` (main proof upload + dispute sheet).
   - *Action:* Promote `KazmoUploadBox` to a general component in Block 1B.
4. **Seven multi-screen UI primitives exist on the board with no mobile component spec:**
   - **Alert / Notice Banner (`KazmoAlert`):** Used on 9 screens (`home` offline `.offline-banner`, `sign-in` `.session-notice`, `lounge-details` closed + `.offer-banner`, `checkout` `.policy-note`, `booking-pending`/`booking-rejected` status + `.policy-note`, `my-bookings` `.policy-note`, `notification-settings` error banner, `help-support` sent banner). Dashboard has `KazmoAlert`; mobile has none.
   - **Toggle / Checkbox / Radio (`KazmoToggle`):** Used on 5 screens (`sign-up` checkbox, `search` filter switch, `checkout` payment radio, `active-session` extend radio, `notification-settings` 5 switches). Dashboard has `KazmoToggle`; mobile has none.
   - **Stepper (`KazmoStepper`):** Used on 2 screens (`room-details` players/controllers `screens-2.js:210-212`, `active-session` extras sheet `screens-3.js:248`).
   - **Countdown Banner (`KazmoCountdownBanner`):** Used on 3 screens (`checkout` `screens-3.js:70`, `transfer-sheet` `screens-3.js:121`, `tournament-details` payment sheet `screens-5.js:73`).
   - **Progress Bar (`KazmoProgressBar`):** Used on 5 screens (`reviews` rating bars, `profile` tier card, `redeem-points` tier + mission card, `tournaments` card, `tournament-details` player slots).
   - **Progress Timeline (`KazmoTimeline`):** Used on 2 screens (`booking-pending`, `booking-rejected`, `screens-3.js:151-157`).
   - **Horizontal Search Result Card (`KazmoSearchLoungeCard`):** `search` (`screens-2.js:108-118`) uses a horizontal 92×92 thumbnail card, completely distinct from `KazmoLoungeCard`'s 2-column vertical 115 px card. The codebase already has `SearchLoungeCard`, but `04-components/mobile.md` only specifies the vertical card.
   - *Action:* Add all seven to Block 1B/1C so screen agents do not invent one-off widgets.
5. **Single-screen local structures on the board that are omitted even from the 14 local components list:**
   - *Where:* `.category-card` and `.points-pill` (`home`), `.amenity` chips (`lounge-details`, `room-details` — actually 2 screens), `.time-grid`/`.time-cell` (`booking`), `.booking-card` + `.meta-grid` (`my-bookings`, `booking-pending`, `booking-rejected` — 3 screens), `.social-btn` + `.divider-label` (`sign-in`, `sign-up` — 2 screens), `.scoreboard` + `.result-option` (`tournament-match`), `.code-plate` (`redeem-points` success dialog), FAQ accordion + select dropdown (`help-support`), `specTile` (`room-details`).
   - *Action:* Keep truly single-screen widgets local to their screen block (documented with exact dimensions in Section 5); extract `MetaGrid` and `SocialAuthRow` as small shared helpers in their owning blocks.
6. **Component used once that should not be general:**
   - *Where:* `KazmoStatTile` (`04-components/mobile.md:368-380`) claims 2 screens (`tournament-details`, `tournament-history`). On `tournament-details` (`screens-5.js:48-50`), the board uses dark translucent inline cards (`rgba(255,255,255,.08)`), not `.stat-tile`. Only `tournament-history` uses `.stat-tile`.
   - *Action:* Either add a `dark` tone to `KazmoStatTile` so both screens genuinely share it, or demote it to local in Block 6. (Section 5 adds `tone: standard | darkTranslucent` so both screens share it cleanly.)

### 3.3 Missing States, Flows, and Artboard Defects

7. **26+ component states have no mobile artboard specimen** (listed in `08-open-questions.md` lines 17–44: button loading/pressed/focus, card selected/pressed, field focus/disabled/success, dialog submitting/error, footer busy, toast error/warning/action, avatar fallback/group stack, etc.).
   - *Action:* Specify every interactive state deterministically via tokens in Block 1A/1B and verify in the Block 1C debug gallery.
8. **Missing screen states on the board:**
   - Zero state exports for `sign-up`, `verify-otp`, `complete-profile`, `edit-profile` (no validation error, loading/submitting, or delete-account confirmation dialog), `booking-pending`, and `booking-rejected`.
   - Unexported states that exist in JS only: `room-details` `booked` (`screens-2.js:183`) and `booking-confirmed` `pending` & `upload-failed` (`screens-3.js:192`) are coded in `screens-*.js` but missing from `design/screens/states/` and `mobile-index.md`.
   - Missing content variants: `home` without an active live session and `home` empty lounges; `tournament-details` Bracket and Prizes tabs; `my-bookings` Past and Cancelled tabs; `my-vouchers` Used and Expired tab bodies.
   - Missing screens for existing app flows: Forgot Password (`sign-in` has a "Forgot password?" link and repo has `forgot_password/otp_verification_screen.dart`, but no email-entry/reset artboard); Write Review (`interactive_rating_input.dart` exists in repo, board only has read-only `reviews`).
   - *Action:* Implement JS-defined states (`room-details` booked, `booking-confirmed` pending/upload-failed) in Blocks 3–4. For missing error/loading/confirmation states (e.g., `edit-profile` delete confirmation), compose from Block 1A/1B primitives (`KazmoDialog`, `KazmoTextField.error`, `KazmoButton.loading`) without altering existing Cubit flows. Do not invent Bracket/Prizes or Forgot Password layouts beyond existing app widgets.
9. **Board fixture, copy, and localization defects:**
   - `sign-up`, `verify-otp`, and `complete-profile` all call `authTop()` (`screens-1.js:58-63`), which renders `"حساب جديد؟" / "New here?"` on screens where the user is already signing up or completing a profile.
   - `active-session` extend sheet (`screens-3.js:243`) renders the same price (`60` → `+48 EGP`) for 30, 60, and 90 minutes.
   - `my-vouchers` (`screens-4.js:186`) renders a nonsensical `"خصم 0 ج.م" / "0 EGP off"` expired voucher.
   - Hardcoded Arabic time/currency leaks into English mode (`6:00 م`, `192.00 ج.م` in `screens-3.js:38,78,193,268`, `screens-5.js:46`) and English dates leak into Arabic mode (`09 Dec 2026`, `15 Dec 2026`).
   - Arabic typos (`ات راجع` in `screens-3.js:158`, `مساعده` in `screens-3.js:228`) and MSA copy on auth/maintenance screens (`screens-1.js`) violating `03-product-rules.md`'s Egyptian colloquial rule.
   - *Action:* Never hardcode board fixture strings in Flutter; bind to existing localization files (`assets/translations/ar.json`, `en.json`) and live Cubit data.

### 3.4 Token, Spacing, Radius, Type, and Accessibility Drift on the Board

10. **Off-scale radii in `design/`:** `22 px` (`onboarding` card, `force-update` icon), `14 px` (home/search 44×44 icon buttons), `13 px` (`searchResult` thumb), `10 px` (`skeletonList` bottom bar), `8 px` (`skeleton`, `.tab.active:after`). Also `.radius24` in `styles.css:133` actually declares `border-radius: 20px`.
    - *Action:* Snap all off-scale radii to the 6-value target set (`4, 12, 16, 20, 24, 999`): 22 → 20, 14/13/10 → 12, 8 → 4 (or 12 for skeleton bars).
11. **Off-scale avatar sizes:** `48 px` (`sign-up`), `82 px` (`edit-profile`), `86 px` (`complete-profile`) are outside the `32/36/44/58/62` token list.
    - *Action:* Support `48` and `82` (standardizing `complete-profile` 86 → 82, or snapping both to `62` if strict) — record as a one-line decision before Block 2; Section 5 snaps `sign-up` to `44` and uses `62` (`lg`) on profile-photo editors unless an `xl: 82` token is added.
12. **Hardcoded non-token colors in `design/styles.css` & `screens-*.js`:** `#0B0B10` (brand mark), `#1877F2` (Facebook), `#E60000` (Vodafone Cash), `#047857` (open/offer pills), `#065F46` (toast success), `#A5B4FC` / `#C7D2FE` / `#818CF8` / `#8B5CF6` (purple/indigo accents), `#1E293B` / `#0F172A` (tournament dark surfaces).
    - *Action:* Replace `#047857` and `#065F46` with `success`; replace `#1E293B`/`#0F172A` with `live` / `surfaceRaised` dark; keep `#1877F2`, `#E60000`, and `#0B0B10` strictly as third-party/brand-mark constants inside their dedicated widgets.
13. **Typography drift:** `15 px` on `.stepper .step-val` and `.date-chip .n` (Dashboard-only `Subtitle`); `12/19` on `.dialog-desc` (Caption is `12/18`); `28/42` on `reviews` score (Display is `28/36`); `lounge-card .name` is `16/22/600` in CSS vs. `14/20/700` in `04-components/mobile.md`; `home-header .lounge-card .price-pill` shrinks to `12/16` vs. `18/24/700`.
    - *Action:* Snap `12/19` → `Caption (12/18/400)`, `28/42` → `Display (28/36/700)`, `15/700` → `Title (16/22/600)` or `BodyStrong (14/20/600)`.
14. **Minimum touch-target violations (< 48×48 logical px):** `.back-btn`/`.icon-btn` (38×38), `.lounge-card .heart` (27×27), `.stepper .step-btn` (32×32), `.chip` (36 h), `.segmented .seg` (32 h), `.btn-sm` (40 h).
    - *Action:* Keep visual box sizes as designed, but wrap every interactive control in a minimum 48×48 logical px hit area (`MaterialTapTargetSize.padded` / `ConstrainedBox(minWidth: 48, minHeight: 48)`).
15. **Unresolved Block 0 / PR #120 technical decisions:**
    - `AppSizes` uses ScreenUtil (`.h`/`.w`/`.r`) while Block 0 tokens are unscaled logical pixels.
    - `FontsManager` uses platform font for English and scales Arabic `×1.12` + bumps weight `400→500`, whereas `AppTypographyTokens` uses `Tajawal` for both locales and `+2 px` Arabic line-height.
    - 16 legacy `PlaySpotColors` properties (`coral`, `cyan`, `gold`, `secondaryAccent`, `surfaceSunken`, etc.) have no keep/drop decision.
    - PR #120 invented `fast (100 ms)`, `standard (150 ms)`, `emphasized (200 ms)`, and 4 curves; 20 existing widgets exceed 200 ms; 0 widgets check `MediaQuery.disableAnimations`.
    - Dashboard screen build remains 100% blocked (0 screen artboards).

---

## 4. Contradictions

1. **Skeleton shimmer vs. static:** `02-tokens.md` / `design/styles.css:535` define `1.4s linear infinite` shimmer, `04-components/mobile.md:136` says static with no shimmer, and Block 0 caps transitions at 200 ms — **follow `02-tokens.md` + PR #120** (1.4 s looping shimmer exempt from transition cap, disabled under `MediaQuery.disableAnimations`).
2. **Six hero tokens vs. flat board:** `02-tokens.md:40-49` assigns six hero gradients/patterns to seven mobile cards, while `design/styles.css` and all 36 artboards use none of them — **follow the approved `design/` board** until hero artboards exist.
3. **Button heights:** `03-product-rules.md:11` / `02-tokens.md:94` mandate 48 px (40 px compact in `04-components/mobile.md`), while `screens-*.js` uses inline 32/38/42/44/46/52 px — **follow `06-drift-and-decisions.md` #1 (48 px default, 40 px compact)** for target consistency.
4. **Checkout voucher input height:** `screens-3.js:89` uses 42 px while `02-tokens.md:95` / `04-components/mobile.md:155` mandate 56 px — **follow `02-tokens.md` (56 px)** to eliminate field height drift.
5. **Transfer sheet anchor:** `screens-3.js:139` anchors `top: 16px; max-height: none`, while `02-tokens.md:99` / `06-drift-and-decisions.md` #3 mandate bottom-anchored 90% max-height — **follow `06-drift-and-decisions.md` #3 (bottom-anchored 90% sheet)** for uniform sheet dismissal.
6. **Footer total font size:** `styles.css:371` / `.kv-row.total` / `.billing-total` use 20 px while `02-tokens.md:61` / `06-drift-and-decisions.md` #4 define Price as 18/24/700 — **follow `06-drift-and-decisions.md` #4 (18/24/700)** so all monetary totals share one type token.
7. **Search field height:** `styles.css:321` uses 48 px, `tournaments` uses 46 px, and `search` / `02-tokens.md:101` use 44 px — **follow `02-tokens.md` / `06-drift-and-decisions.md` #6 (44 px)** across Home, Search, and Tournaments.
8. **Segmented control height:** `styles.css:226` / `04-components/mobile.md:249` use 32 px segments while `home` overrides to 36 px — **follow `06-drift-and-decisions.md` #7 (32 px segment in 4 px padded track)** with a 48 px hit area.
9. **Toast success color:** `styles.css:542` hardcodes `#065F46` while `06-drift-and-decisions.md` #9 mandates `--success` — **follow `06-drift-and-decisions.md` #9 (`AppColorTokens.success`)** with `onAccent` text in light mode and `canvas` (`#0B0F17`) text in dark mode to preserve contrast on `#34D399`.
10. **Bottom nav active fill (light mode):** `04-components/mobile.md:180` lists `accent` / `on-accent`, while `styles.css:364-365` uses `live` (`#111827`) in light mode and `accent` (`#6265F1`) in dark mode — **follow `design/styles.css` (`live` light, `accent` dark)** because it matches all root artboards.
11. **Status pill dot size:** `04-components/mobile.md:92` says 5 px while `styles.css:213` uses 6 px (`.dot`) and 5 px only on `.open-pill` — **follow 6 px** on `KazmoStatusPill` (matches CSS base and dashboard `KazmoStatusChip`).
12. **Lounge card title & price size:** `04-components/mobile.md:361` says name `14/20/700` and price `18/24/700`, while `styles.css:345,354` uses name `16/22/600` and `12/16` price pill on Home — **follow `styles.css` (`Title 16/22/600` name; `Label 13/16/600` compact price pill in 2-col grid, `Price 18/24/700` in horizontal `SearchLoungeCard`)** so Arabic `"من 120 ج.م"` fits 173 px grid cards without wrapping.
13. **Stat tile surface & value size:** `04-components/mobile.md:375` says `surface-subtle` and `20/28/700`, while `styles.css:507-508` uses `surface` + 1 px `border` and `16/700` — **follow `styles.css` (`surface` + `border`, `Title 16/22/600`)** so 3-column tiles fit 390 px screens cleanly.
14. **Arabic & English typography (code vs. board):** `FontsManager` uses platform font for English and scales Arabic `×1.12` + weight `400→500`, while `02-tokens.md:68` / `styles.css:161-169` use `Tajawal` for both locales and `+2 px` Arabic line-height with unchanged size/weight — **follow `02-tokens.md`** so Flutter matches the approved board.
15. **Token scaling (ScreenUtil vs. logical px):** `AppSizes` scales via ScreenUtil (`.h`/`.w`/`.r`), while Block 0 tokens are unscaled logical pixels — **follow Block 0 (unscaled logical pixels)** so 48 px hit targets and 1 px borders never degrade on small phones.
16. **Focus ring on mobile:** `06-drift-and-decisions.md` B#15 says mobile defines no focus ring, while `04-components/mobile.md` requires visible focus rings and `styles.css:258,266` defines `2 px accent` / `3 px accent-soft` outlines — **follow `AppElevationTokens.focusRing`** (`2 px surface + 2 px accent`) uniformly on mobile focusable widgets.
17. **Active theme palette (`PlaySpotColors` vs. `AppColorTokens`):** Current `PlaySpotColors` uses `#E6E9F2`/`#07080D`/`#11131D` with card shadows, while `02-tokens.md` uses `#F8F9FB`/`#0B0F17`/`#121826` with zero card shadows — **follow `AppColorTokens`** via one explicit Block 1A cutover.
18. **Copy register:** `03-product-rules.md:12` mandates Egyptian colloquial Arabic, while `screens-1.js` uses Modern Standard Arabic on auth/maintenance — **follow `03-product-rules.md`** and existing `assets/translations/ar.json` keys.
19. **Screen index vs. board JS:** `05-screens/mobile-index.md` disagrees with `screens-*.js` on 9 screens (`my-bookings`, `terms`, `tournament-details`, `notifications`, `complete-profile`, `room-details`, `home`, `help-support`, `booking-pending/rejected`) — **follow `design/js/screens-*.js`** as the rendered artboard truth.
20. **Draft PR base branch:** `07-build-plan.md:4` says target `dev`, while Block 0 PR #120 targets `ui/build` — **follow `ui/build`** until the full UI sequence is complete and reviewed.

---

## 5. The Plan

**Global rules for every block below:**
- Base every block branch off `ui/build` and open a draft PR against `ui/build`. Never merge.
- Presentation only: zero changes to Cubits, BLoCs, Usecases, Repositories, Datasources, RPCs, migrations, or `pubspec.yaml`.
- Use only unscaled logical pixels from `AppSpacingTokens`, `AppRadiusTokens`, `AppComponentTokens`, `AppColorTokens`, `AppTypographyTokens`, `AppElevationTokens`, and `AppMotionTokens`. No raw hex literals (except documented brand-mark/third-party constants `#0B0B10`, `#1877F2`, `#E60000`) and no `BorderRadius.circular(<literal>)`.
- All user-facing copy MUST use existing localization keys (`assets/translations/ar.json`, `en.json`), never hardcoded strings. All numbers/prices/codes MUST use Western digits in an LTR isolate (`Directionality(textDirection: TextDirection.ltr, ...)` + `FontFeature.tabularFigures()`).
- Minimum interactive hit area is 48×48 logical px on every tappable control even when visual chrome is smaller (e.g., 38 px icon button, 36 px chip, 32 px stepper/segment, 27 px heart).
- **RTL directionality & icon mirroring convention (mandatory for every block):**
  - Use an icon that mirrors on its own (`matchTextDirection: true`) where one exists (e.g., `Icons.arrow_back_rounded`, `Icons.chevron_right`, `Icons.arrow_forward_ios`, `Icons.star_half_rounded`), and **never** flip it by hand (`Transform.flip` or `Transform.scale(scaleX: -1)`).
  - Where no auto-mirroring icon exists, flip it **exactly once**, and list in the block report which icons were flipped by hand and why.
  - Any component that positions something `left` or `right` (rather than leading/trailing via directional widgets) MUST include an RTL test assertion.
- Every block ends with `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos`, and `flutter test`.

---

### Block 1A — Theme Cutover & Core Primitives

- **Goal:** Switch `ThemeData` onto `AppColorTokens` / `AppTypographyTokens` (flat, zero card shadows, Tajawal + Arabic `+2 px` line-height) and align the 8 foundational primitives to the mobile spec.
- **Exact files to create or change:**
  - Change: `lib/art_core/theme/app_theme.dart`, `lib/art_core/theme/play_spot_theme.dart`
  - Change: `lib/art_core/widgets/text/app_text.dart`, `lib/art_core/widgets/text/font_manager.dart`, `lib/art_core/widgets/text/price_widget.dart`
  - Change: `lib/art_core/widgets/buttons/app_button.dart` (and `lib/art_core/widgets/buttons/res/*`)
  - Change: `lib/art_core/widgets/text_field/app_text_field.dart`
  - Change: `lib/art_core/widgets/cards/play_spot_surface_card.dart`
  - Change: `lib/art_core/widgets/badges/play_spot_status_pill.dart`
  - Change: `lib/art_core/widgets/chips/play_spot_filter_pill.dart`
  - Change: `lib/art_core/widgets/logo/logo_widget.dart`
  - Create: `lib/art_core/widgets/avatar/kazmo_avatar.dart`
  - Create: `test/widget/art_core/block_1a_primitives_test.dart`
- **Components & screens covered:**
  - `KazmoButton` (maps to `AppButton`), `KazmoTextField` (maps to `AppTextField`), `KazmoCard` (maps to `PlaySpotSurfaceCard`), `KazmoMoneyDisplay` (maps to `PriceWidget`), `KazmoStatusPill` (maps to `PlaySpotStatusPill`), `KazmoChip` (maps to `PlaySpotFilterPill`), `KazmoBrandLockup` (maps to `LogoWidget`), `KazmoAvatar` (new).
  - No product screens refactored directly (screens inherit updated theme values passively).
- **Tokens allowed:**
  - Colour: `canvas`, `surface`, `surfaceSubtle`, `surfaceRaised`, `border`, `borderStrong`, `borderControl`, `ink`, `ink2`, `inkMuted`, `accent`, `accentPress`, `accentSoft`, `accentBorder`, `onAccent`, `success`, `successSoft`, `warning`, `warningSoft`, `danger`, `dangerSoft`, `live`.
  - Type: all 10 shared roles + `timer` + `wordmark` (Tajawal UI, Orbitron wordmark, Arabic `+2 px` line-height & `0` tracking).
  - Radius: `r4`, `r12`, `r16`, `r20`, `r999`.
  - Spacing: `s4`, `s8`, `s12`, `s16`, `s24`.
  - Component: button `48/12` (compact `40/12`), field `56/12`, status pill `24`, chip `36`, avatar `32/36/44/58/62`.
  - Elevation: `shadowCard` (`none`), `focusRing`.
- **Exact specification for the agent:**
  - `app_theme.dart`: bind `scaffoldBackgroundColor: colorTokens.canvas`, card radius `16` with `1 px border` and `elevation: 0`, bottom sheet top radius `20`, dialog radius `20`, chip radius `999`, input radius `12` with `surface` fill and `borderControl` 1 px border. Set `PlaySpotColors.cardShadow` and `accentButtonShadow` to empty lists `const []` so all 59 legacy shadow sites flatten immediately.
  - `AppText` / `FontsManager`: add missing variants `price` (`18/24/700`), `overline` (`11/14/600`), `timer` (`28/36/700`). Remove the Arabic `×1.12` scale and `400→500` weight override; apply `Tajawal` for both locales and `+2 px` line-height + `0` letter-spacing when `Directionality.of(context) == TextDirection.rtl`.
  - `AppButton` (`KazmoButton`): variants `primary` (`accent`/`onAccent`), `secondary` (`surface`/`ink`/`borderControl` 1 px), `soft` (`accentSoft`/`accent`), `ghost` (transparent/`accent`), `danger` (`danger`/`onAccent`), `dangerOutline` (transparent/`danger` + 45% `danger` border), `white` (`#FFFFFF`/`#111827`), `iconOnly` (48×48). Heights: `48` default, `40` compact (`minTapTarget: 48`), radius `12`, horizontal padding `16` (`12` compact), icon `18`, gap `8`, label `Label 13/16/600`. Loading replaces leading icon with 16 px spinner and blocks taps. Disabled uses `surfaceSubtle` fill + `inkMuted` text. Visible `focusRing` on keyboard focus.
  - `AppTextField` (`KazmoTextField`): outer `Label 13/16/600` + red `*` if required, `8 px` gap, `56 px` height container (`minHeight: 88` when `maxLines > 1`), radius `12`, `16 px` horizontal padding, `8 px` gap, `17–18 px` leading icon (`ink2`), `Body 14/20/400` input, `inkMuted` hint, `borderControl` 1 px border (`accent` + 3 px `accentSoft` glow on focus; `danger` border + `dangerSoft` fill on error), `11/16` helper (`inkMuted`) or error (`danger`) line below.
  - `PlaySpotSurfaceCard` (`KazmoCard`): radius `16`, `1 px border`, `surface` fill, `0` shadow. Variants: `padded` (16), `tight` (12), `flush` (0), `dark` (`live` fill, no border), `subtle` (`surfaceSubtle` fill).
  - `PriceWidget` (`KazmoMoneyDisplay`): variants `amount`, `discountPair` (struck `Caption 12/18` `inkMuted` + `6 px` gap + current), `negative` (`danger`), `unknown` (`—` + note). Sizes: `price` (`18/24/700`), `compact` (`13/16/600`), `display` (`28/36/700`). Always LTR-isolated Western tabular numerals + localized currency (`ج.م` / `EGP`). Never recalculates totals.
  - `PlaySpotStatusPill` (`KazmoStatusPill`): min-height `24`, radius `999`, padding `4 v / 8 h`, gap `4`, `Overline 11/14/600`, optional `6 px` dot. Tones: `neutral` (`surfaceSubtle`/`ink2`), `accent` (`accentSoft`/`accent`), `success` (`successSoft`/`success`), `warning` (`warningSoft`/`warning`), `danger` (`dangerSoft`/`danger`), `live` (`live`/`onAccent` + `success` dot), `darkSoft` (`white` 13% bg, `white` 15% border, `white` text).
  - `PlaySpotFilterPill` (`KazmoChip`): visual height `36` (48 touch target), radius `999`, padding `0 / 12`, gap `4`, `14 px` icon, `Label 13/16/600`. Variants: `filter` (`surface`/`borderControl`), `active` (`accent`/`onAccent`, bold), `soft` (`surfaceSubtle`, no border), `accentSoft` (`accentSoft`/`accentBorder`/`accent`), `disabled` (`surfaceSubtle`/`border`/`inkMuted`, 65% opacity).
  - `LogoWidget` (`KazmoBrandLockup`): `K` mark box (`44×44` radius `12` default; `34×34` small; `64×64` radius `20` large) in `#0B0B10` with white Orbitron `K` (`24/18/34 px`) and `accent` dot (`8/6/11 px`) at top-end. Lockup renders `Directionality(ltr)` row: `K` mark + `8 px` gap + Orbitron `30/30/700` `AZMO`. Text-only renders Orbitron `30/30/700` `KAZMO`.
  - `KazmoAvatar`: circle (`r999`) at sizes `32, 36, 44, 58, 62`; tones `accent`, `soft` (`accentSoft`/`accent`), `purple` (linear `#4338CA` → `#8B5CF6`), or `photo` with initials fallback. Optional `badge` widget at bottom-end.
- **Definition of Done (verifiable without seeing the board):**
  - `ThemeData.cardTheme.elevation == 0`, `scaffoldBackgroundColor == AppColorTokens.light.canvas` (and dark), `PlaySpotColors.cardShadow.isEmpty`.
  - Widget tests verify all 8 primitives in light + dark and RTL + LTR: heights (`48`/`40` button, `56` field, `24` pill, `36` chip), zero shadows on card/button, Arabic `+2 px` line-height, LTR-isolated numerals on `PriceWidget`, and `K` left of `AZMO` in RTL.
  - `dart format`, `flutter analyze --fatal-infos`, and full `flutter test` pass.
- **Prerequisites:** Block 0 (PR #120) merged onto `ui/build`.
- **Must NOT do:** Do not touch any feature screen in `lib/features/`, do not remove legacy `PlaySpotColors` properties that are still referenced (repoint their values to `AppColorTokens` instead), and do not wire `hero-*` tokens.

---

### Block 1B — Navigation, Controls, Overlays & Missing Multi-Screen Primitives

- **Goal:** Build and align all shell, overlay, feedback, and input-control components—including the 6 missing multi-screen primitives discovered on the board.
- **Exact files to create or change:**
  - Create: `lib/art_core/widgets/navigation/kazmo_app_bar.dart`
  - Create: `lib/art_core/widgets/navigation/kazmo_bottom_navigation.dart`
  - Change: `lib/art_core/widgets/layout/sticky_bottom_bar.dart`
  - Create: `lib/art_core/widgets/controls/kazmo_segmented_control.dart`
  - Create: `lib/art_core/widgets/controls/kazmo_tabs.dart`
  - Create: `lib/art_core/widgets/controls/kazmo_toggle.dart`
  - Create: `lib/art_core/widgets/controls/kazmo_stepper.dart`
  - Create: `lib/art_core/widgets/lists/kazmo_list_row.dart`
  - Create: `lib/art_core/widgets/lists/kazmo_summary_row.dart`
  - Create: `lib/art_core/widgets/lists/kazmo_timeline.dart`
  - Change: `lib/art_core/widgets/text_field/home_search_bar.dart`
  - Change: `lib/art_core/widgets/layout/app_dialog.dart`
  - Change: `lib/art_core/widgets/layout/app_bottom_sheet.dart`
  - Change: `lib/art_core/widgets/notifications/game_hud_toast.dart`
  - Change: `lib/art_core/widgets/layout/app_state_view.dart`
  - Create: `lib/art_core/widgets/feedback/kazmo_alert.dart`
  - Create: `lib/art_core/widgets/feedback/kazmo_countdown_banner.dart`
  - Create: `lib/art_core/widgets/feedback/kazmo_progress_bar.dart`
  - Change/Promote: `lib/art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart` (expose/align as `KazmoUploadBox`)
  - Create: `test/widget/art_core/block_1b_components_test.dart`
- **Components & screens covered:**
  - `KazmoAppBar`, `KazmoBottomNavigation`, `KazmoFooterBar` (`StickyBottomBar`), `KazmoSegmentedControl`, `KazmoTabs`, `KazmoListRow`, `KazmoSummaryRow`, `KazmoSearchField` (`HomeSearchBar`), `KazmoDialog` (`AppDialog`), `KazmoSheet` (`AppBottomSheet`), `KazmoToast` (`GameHudToast`), `KazmoEmptyState` & `KazmoErrorState` (`AppStateView`), plus new `KazmoAlert`, `KazmoToggle`, `KazmoStepper`, `KazmoCountdownBanner`, `KazmoProgressBar`, `KazmoTimeline`, `KazmoUploadBox`.
- **Tokens allowed:** All `SHARED` + `MOBILE` tokens in `02-tokens.md` (excluding `hero-*`), plus `AppElevationTokens.shadowBar`, `shadowDialog`, `focusRing`, and `AppMotionTokens`.
- **Exact specification for the agent:**
  - `KazmoAppBar`: height `56`, horizontal padding `16`, 3-column layout (`40` start / `1fr` centered title `Heading 20/28/700` + optional `Overline 11/14/600` `ink2` subline / `40+` end). Start slot shows circular `38×38` back button (48 hit target, `surface` + `1 px border`, `arrowRight` in RTL / `arrowLeft` in LTR) when `back == true`, empty `SizedBox(width: 40)` when `back == false` (root tabs). Also export `KazmoHeroOverlayButton` (`38×38` circle, 48 hit target, `white` 12% bg, `white` 18% border, `white` icon) for dark photo heroes.
  - `KazmoBottomNavigation`: floating bar positioned `14 px` above bottom safe area, `16 px` horizontal margins, height `64`, radius `20`, `surface` bg, `1 px border`, `0` shadow, padding `8 v / 12 h`. Exactly 3 items (`home`, `bookings`, `profile`), each `48 px` tall, `r999`, `8 px` gap, `22 px` icon + `Caption 12/18/600` label always visible. Active pill fill: `live` (`#111827`) + `onAccent` in light mode; `accent` (`#6265F1`) + `onAccent` in dark mode.
  - `KazmoFooterBar` (`StickyBottomBar`): full-width bottom bar, `surface` bg, `1 px` top `border`, `shadowBar` in light mode / `none` in dark mode, padding `12 top / 16 h / 16 bottom` + bottom safe area. Supports side-by-side (`label 11/14 ink2` + `KazmoMoneyDisplay(price 18/24/700)` on start, `KazmoButton` min-width `150–170` on end) and stacked (summary row + full-width `KazmoButton` + optional `11/14` footer note).
  - `KazmoSegmentedControl`: `surfaceSubtle` track, `r999`, `4 px` padding, `4 px` gap. Each segment `32 px` visual height (`48` hit target), `r999`, `Label 13/16/600`. Active: `surface` bg + `ink` bold in light mode; `accent` bg + `onAccent` bold in dark mode.
  - `KazmoTabs`: horizontal row with `1 px` bottom `border`, `16 px` gap, `44 px` height (`48` hit target), `Label 13/16/600` (`ink2` inactive, `accent` bold active + `2 px` bottom `accent` indicator). Optional count badge.
  - `KazmoToggle`: `checkbox` (`18×18`, `r4`, `2 px borderControl`, `accent` fill + white check when checked), `radio` (`18×18`, `r999`, `2 px borderControl`, `accent` fill + `10 px` white check when on), `switch` (`38×22`, `r999`, `borderStrong` off / `accent` on, `16×16` white thumb inset `3 px`, instant transition per board `transition: none`). All wrapped in 48×48 hit target.
  - `KazmoStepper`: row with `16 px` gap; minus (`32×32` circle, `2 px accent` border, `accent` icon, 48 hit target), value (`minWidth: 42`, centered `Title 16/22/600` tabular LTR), plus (`32×32` circle, `accent` fill, `onAccent` icon, 48 hit target).
  - `KazmoListRow`: min-height `56`, padding `12 v / 0 h`, `12 px` gap, optional `36×36` `r12` leading icon container (tones: `neutral`, `accent`, `success`, `warning`, `danger`), `BodyStrong 14/20/600` label + optional `Caption 12/18 ink2` value, optional trailing badge/toggle, optional `16 px` directional chevron (`chevronLeft` RTL / `chevronRight` LTR, `inkMuted`), `1 px` bottom `border` except when `isLast == true`.
  - `KazmoSummaryRow`: min-height `36`, `8 px` vertical padding, `12 px` gap. Normal: `Caption 12/18 ink2` key + `BodyStrong 14/20/600` value aligned inline-end. Discount: `success` value. Total: `1 px` top `border`, `12 px` top padding, `BodyStrong 14/20/700 ink` key + `Price 18/24/700 accent` value.
  - `KazmoSearchField` (`HomeSearchBar`): height `44`, radius `999`, `surface` bg, `1 px borderControl`, padding `0 / 16`, `12 px` gap, `17–18 px` search icon (`ink2`), `Label 13/16` (`inkMuted` placeholder / `ink` value), optional clear button when non-empty, optional trailing `28×28` `accentSoft` filter circle.
  - `KazmoDialog` (`AppDialog`): scrim (`AppColorTokens.scrim`), centered `320 px` max-width container, `surface` bg, `r20`, `24 px` padding, `shadowDialog`. Top `54×54` circle icon (`successSoft`/`success`, `warningSoft`/`warning`, `dangerSoft`/`danger`), `12 px` gap, `Heading 20/28/700` title, `8 px` gap, `Caption 12/18/400 ink2` description, optional `extra` widget (e.g., QR or code plate), `16 px` gap, vertically stacked full-width `48 px` `KazmoButton` actions with `8 px` gap. Supports `busy` (disables actions, shows spinner on primary) and inline `error` alert.
  - `KazmoSheet` (`AppBottomSheet`): scrim, bottom-anchored `surface` container, top radius `20`, `maxHeight: 0.90 * screenHeight`, `shadowDialog`, padding `8 top / 16 h / 16 bottom` + bottom safe area. Centered `36×4` `r999` `borderStrong` grabber (`12 px` bottom margin), header row (optional `Overline 11/14 ink2` eyebrow + `Heading 20/28/700` title + `38×38` close button with 48 hit target), scrollable `Flexible` body, optional sticky `12 px` top-padded `actions` footer.
  - `KazmoToast` (`GameHudToast`): positioned `16 px` horizontal margins, `112 px` from bottom (or above sticky footer), `r12`, padding `12 v / 16 h`, `8 px` gap, `16 px` icon, `Caption 12/18` message, optional action, `shadowDialog`. Neutral: `ink` light / `surfaceRaised` dark with inverse text; Success: `success` bg with `onAccent` (light) / `canvas` (dark); Warning/Error: `warning`/`danger` bg with contrast-checked foreground.
  - `KazmoEmptyState` & `KazmoErrorState` (`AppStateView`): padding `32 v / 16 h`, centered column, `8 px` gap. `64×64` `r20` icon box (`accentSoft`/`accent` for empty, `dangerSoft`/`danger` for error), `Heading 20/28/700` title, `Body 14/20/400 ink2` description (`maxWidth: 300`, centered), optional `KazmoButton.secondary` (`compact: true` / `40 h`, 48 hit target) for action or retry (`retrying` shows spinner).
  - `KazmoAlert`: `r12`, padding `12`, `8 px` gap, `1 px` tinted border (24% tone), `toneSoft` fill (`info`=`accentSoft`, `warning`=`warningSoft`, `danger`=`dangerSoft`, `success`=`successSoft`), leading `16–18 px` icon, optional bold title + `Caption 12/18` body, optional trailing compact action button (e.g., offline Retry).
  - `KazmoCountdownBanner`: `r16`, padding `12`, `8 px` gap, `warningSoft` fill + 24% `warning` border (`dangerSoft` + 30% `danger` border when `expired`), clock/alert `18 px` icon, `Overline 11/14/700` label + `Label 13/16/700` tabular LTR timer (`09:45` / `00:00`), optional trailing `Caption 12/18` note (`maxWidth: 130`).
  - `KazmoProgressBar`: height `6`, `r999`, track `white` 18% on dark surfaces / `surfaceSubtle` on light surfaces, fill `accent` (or supplied color), clamped `0.0..1.0`.
  - `KazmoTimeline`: vertical list of steps separated by `1 px border`, `12 px` vertical padding, `12 px` gap; `24×24` circular dot (`done`: `successSoft`/`success` check; `current`: `warningSoft`/`warning` clock; `rejected`: `dangerSoft`/`danger` x; `locked`: `surfaceSubtle`/`inkMuted` lock) + `BodyStrong 14/20/600` title + `Caption 12/18 ink2` subtitle.
  - `KazmoUploadBox`: `r12`, `2 px` dashed `borderStrong` (`success` when `attached`, `danger` when `error`), `surfaceSubtle` bg (`successSoft` when `attached`), `12 px` padding; centered icon + `BodyStrong` title + `Caption ink2` subtitle/filename; when not attached and `showSourceButtons == true`, two equal-width compact secondary buttons (`Camera`, `Gallery`) with `8 px` gap.
- **Definition of Done:**
  - All 19 components exist and are covered by `block_1b_components_test.dart` in light/dark and AR/EN.
  - Every interactive control has a ≥ 48×48 hit target; `KazmoAppBar(back: false)` renders no back button; `KazmoSheet` caps at 90% height; `KazmoDialog` caps at 320 px width; `KazmoBottomNavigation` uses `live` in light and `accent` in dark.
  - `dart format`, `flutter analyze --fatal-infos`, and `flutter test` pass.
- **Prerequisites:** Block 1A merged onto `ui/build`.
- **Must NOT do:** Do not modify any feature screen in `lib/features/`, do not change routing in `app_router.dart`, and do not change any Cubit or business rule.

---

### Block 1C — Domain Cards, Skeletons & Debug Component Gallery

- **Goal:** Align the 4 domain cards and shaped skeletons (with 1.4 s shimmer + reduce-motion support), and add a debug-only component gallery.
- **Exact files to create or change:**
  - Change: `lib/art_core/widgets/cards/lounge_card.dart`
  - Change: `lib/art_core/widgets/cards/search_lounge_card.dart`
  - Create: `lib/art_core/widgets/cards/kazmo_tier_card.dart`
  - Create: `lib/art_core/widgets/cards/kazmo_stat_tile.dart`
  - Change: `lib/art_core/widgets/shimmer/base_shimmer.dart`
  - Create: `lib/art_core/widgets/shimmer/kazmo_skeleton.dart`
  - Create: `lib/art_core/debug/kazmo_component_gallery.dart` (strictly `kDebugMode` gated)
  - Create: `test/widget/art_core/block_1c_cards_and_skeletons_test.dart`
- **Components & screens covered:**
  - `KazmoLoungeCard` (`LoungeCard`), `KazmoSearchLoungeCard` (`SearchLoungeCard`), `KazmoTierCard`, `KazmoStatTile`, `KazmoSkeleton` (`page`, `list`, `home`, `profile`, `ticket`), plus debug gallery.
- **Tokens allowed:** All `SHARED` + `MOBILE` tokens (excluding `hero-*`), `AppColorTokens.skeletonGradient`, `AppMotionTokens.shimmerPeriod` (`1400 ms`) + `shouldAnimateShimmer(context)`.
- **Exact specification for the agent:**
  - `KazmoLoungeCard` (2-column grid card): `KazmoCard(flush)` (`r16`, `1 px border`, `0` shadow). Top `115 px` image with bottom dark scrim (`0.02→0.45` black), top-start `7 px` inset open pill (`white` 94% bg, `success` dot 5 px + `success` `Overline 11/14/700`), top-end `7 px` inset `27×27` white circle heart (`danger` icon, wrapped in 48×48 hit target). Body `12 px` padding (`8 v / 12 h` on Home): `Title 16/22/600` name (ellipsis), `4 px` gap, `Caption 12/18 ink2` metadata (`warning` `★ rating` · area · distance), `8 px` gap, `accentSoft`/`accent` `r999` price pill (`Label 13/16/700` compact: `"من 96 ج.م"` or `"96 ج.م"`), optional `4 px` gap + `Overline 11/14/600 ink2` discount note (`"خصم 20% للجلسة · كان 120 ج.م"` — never a bare `-20%`). Image error renders `surfaceSubtle` fallback box.
  - `KazmoSearchLoungeCard` (horizontal list card): `KazmoCard(tight: 12)`, row with `12 px` gap: `92×92` `r12` thumbnail, expanded column with name (`Title 16/22/600` ellipsis) + `KazmoStatusPill(success)` row, `4 px` gap, rating/area/distance `Caption`, `6 px` gap, activity icons + `Caption`, `6 px` gap, `KazmoMoneyDisplay(price 18/24/700 accent)` + `/ساعة` + optional discount note.
  - `KazmoTierCard`: `r16`, `16 px` padding, `live` (`#111827` / `#080B12`) fill, subtle radial top-end indigo glow (`accent` 45% → transparent, `160 px` diameter). Top row: tier `darkSoft` pill (one word) + multiplier `darkSoft` pill (`×1.25`) + optional trailing "Redeem points" chevron (`full` variant only). Middle row (`12 px` top): `Timer/Display 28/36/700` points + `"points available"` caption on start; `"550 points to Gold"` `BodyStrong` white on end (never naming current tier). Bottom (`10 px` top): `KazmoProgressBar` (dark track) + optional `450 / 1000` / `45%` caption row (`full` variant only).
  - `KazmoStatTile`: `r12`, padding `12 v / 8 h`, centered column, `4 px` gap. `standard` tone: `surface` bg, `1 px border`, `Title 16/22/700` value (`ink` or `accent`), `Overline 11/14 ink2` label. `darkTranslucent` tone (for tournament hero): `white` 8% bg, `white` 12% border, `Price 18/24/700` value (`warning` or `white`), `Caption` `white` 60% label.
  - `KazmoSkeleton`: reads `AppMotionTokens.shouldAnimateShimmer(context)`; when true, animates `skeletonGradient` across `200%` width over `1400 ms` linear infinite; when false, renders static `surfaceSubtle`. Five variants: `page` (header line + 48 pill + 3 list cards), `list` (N cards with `52×52 r12` thumb + 2 lines + `48 px r12` bar), `home` (greeting/pills + 44 search + 44 bell + 3 chips + 74 banner + 2×82 category cards + 2×96 lounge cards), `profile` (58 avatar + 3 lines + 2×154 cards + 2 menu groups of 3 & 4 rows), `ticket` (`178 px r16` card + `54 px r12` bar).
  - `KazmoComponentGallery`: debug-only (`assert(kDebugMode)`) scrollable showcase with light/dark + AR/EN toggles rendering every Block 1A–1C component in all states. Not registered in production `app_router.dart` routes.
- **Definition of Done:**
  - All 5 components + gallery build cleanly; `KazmoSkeleton` stops animating when `MediaQueryData(disableAnimations: true)` is pumped in widget tests; `KazmoLoungeCard` never renders a bare percentage badge and renders image fallback cleanly.
  - `dart format`, `flutter analyze --fatal-infos`, and `flutter test` pass.
- **Prerequisites:** Blocks 1A and 1B merged onto `ui/build`.
- **Must NOT do:** Do not wire the gallery into release navigation, do not touch `lib/features/`, and do not add hero-pattern `CustomPainter`s.

---

### Block 2 — Launch, Auth & Terminal Gates (9 Screens)

- **Goal:** Reskin all 9 entry, auth, and terminal gate screens using Block 1A–1B components with zero auth-logic changes.
- **Exact files to create or change:**
  - Change: `lib/features/splash/presentation/splash_screen.dart`
  - Change: `lib/features/onboarding/presentation/onboarding_screen.dart`
  - Change: `lib/features/auth/presentation/sign_in/signin_screen.dart`
  - Change: `lib/features/auth/presentation/sign_up/signup_screen.dart`
  - Change: `lib/features/auth/presentation/forgot_password/otp_verification_screen.dart`
  - Change: `lib/features/auth/presentation/sign_up/complete_profile_screen.dart`
  - Change: `lib/features/auth/presentation/banned_account_screen.dart`
  - Change: `lib/features/app_status/presentation/screens/maintenance_screen.dart`
  - Change: `lib/features/app_status/presentation/screens/force_update_screen.dart`
  - Change: `lib/art_core/widgets/otp/app_otp_field.dart`
  - Create (local): `lib/features/auth/presentation/widgets/auth_social_row.dart`
- **Screens & components covered:**
  - Screens: `splash`, `onboarding`, `sign-in` (+ `session-expired`), `sign-up`, `verify-otp`, `complete-profile`, `banned-account`, `maintenance`, `force-update`.
  - Components: `KazmoBrandLockup`, `KazmoButton`, `KazmoCard`, `KazmoTextField`, `KazmoChip`, `KazmoToggle` (checkbox), `KazmoAvatar`, `KazmoAlert`, `KazmoStatusPill`, `AppOtpField` (`KazmoOTPInput`), `KazmoStepDots` (inline on onboarding), `AuthSocialRow`.
- **Tokens allowed:** Block 1A–1B tokens + `#0B0B10` (brand mark) + `#1877F2` (Facebook icon/text).
- **Exact screen layouts (words & numbers):**
  - `splash`: `canvas` bg with centered radial glow (`accent` 10% light / 18% dark, radius 70%×45% at 50%/42%), centered column (`32 px` gap): `KazmoBrandLockup(large: true)` (`64×64` mark) + `16 px` + Orbitron `30/30/700` `KAZMO` + `Overline 11/14 ink2` tagline + 3-dot loader (`5 px` dots, `8 px` gap, `accent` at 0.35/0.65/1.0 opacity). Bottom `34 px` above safe area: `Caption 12/18 inkMuted` version line. Keep existing bootstrap logic (no artificial `Future.delayed`).
  - `onboarding`: `16 px` horizontal padding, `SafeArea`. Top row: `KazmoBrandLockup()` on start, `KazmoChip(soft)` language toggle + `Skip` text button on end. `16 px` below: `r20` (snapped from 22) `318 px` tall image card with dark bottom gradient (`0.03→0.38`), top-start `darkSoft` step pill (`01 / 03`), bottom-start `KAZMO` overline + `16/22/700` white title. `24 px` below: `Heading 20/28/700` title + `8 px` + `Body 14/20 ink2` description + `16 px` + row of 3 chips (`accentSoft` + 2 `soft`). Pinned bottom (`24 px` above safe area, `16 px` h): centered 3-dot indicator (`6×6` `borderStrong` inactive, `18×6` `r999` `accent` active) + `16 px` + full-width `KazmoButton.primary` (`Next`).
  - `sign-in`: `24 px` padding, scrollable. Top row: language chip (`soft`) on start. If `session-expired`, `KazmoAlert(warning)` above header (`12 px` bottom margin). Centered `KazmoBrandLockup(markOnly)` + `12 px` + `Heading 20/28/700` + `4 px` + `Label/Body ink2` subtitle. `24 px` below: `KazmoCard(padded: 16)` containing `AuthSocialRow` (2 equal-width `48 px` `r12` `surface` + `borderControl` buttons for Google & Facebook `#1877F2`, `12 px` gap), `16 px` divider with centered `"or"` `Overline`, `12 px` gap, Email & Password `KazmoTextField`s (`56 px`), Remember-me / Forgot-password row, full-width `KazmoButton.primary`. Bottom centered sign-up link.
  - `sign-up`: Same centered brand header (`16 px` top), `KazmoCard(padded: 16)` with `AuthSocialRow` (`48 px` canonical height, not 42), divider, optional avatar picker row (`44 px` `KazmoAvatar.soft` dashed `accentBorder` + label/caption), 4 `KazmoTextField`s (Full name, Email, Phone, Password), `KazmoToggle.checkbox` terms row (`12 px` gap), full-width `KazmoButton.primary`, bottom sign-in link. Do NOT show `"New here?"` in top bar.
  - `verify-otp`: Centered brand header + LTR email caption, `32 px` below: `AppOtpField` (LTR row of 6 cells, `48×56`, `r12`, `8 px` gap, `Display 28/36/700`, `borderControl` default / `accent` filled / `accent` + `3 px accentSoft` focus), `16 px` below: resend countdown link, `24 px` below: `KazmoButton.primary`, change-email link, `24 px` below: `KazmoCard(subtle)` info note.
  - `complete-profile`: Centered brand header, `24 px` below: `KazmoAvatar(size: 62, tone: purple)` with `28×28` `accent` camera badge (bordered `3 px canvas`) + `"Change photo"` caption, `16 px` below: `KazmoCard(padded: 16)` with Phone `KazmoTextField` (with helper) + `KazmoButton.primary`, bottom hint caption.
  - `banned-account`: Centered full-height column (`16 px` h padding): `104×104` `dangerSoft` circle with `64×64` `3 px danger` ring + `x` icon, `16 px` + `Heading 20/28/700`, `8 px` + `Body ink2` (`maxWidth: 300`), `24 px` + `KazmoCard(padded: 16, maxWidth: 320)` tinted `danger` border with `REASON` overline + reason text, `32 px` + stacked `KazmoButton.primary` (Contact) + `KazmoButton.secondary` (Log out) (`8 px` gap).
  - `maintenance`: Centered column: `KazmoBrandLockup(large: true)`, `32 px` + `120×120` `accentSoft` circle (`1 px accentBorder`) with `72×72` `2.5 px accent` ring + settings icon, `24 px` + `Heading` + `8 px` + `Body ink2`, `24 px` + `KazmoCard(subtle, maxWidth: 310)` with Status (`KazmoStatusPill.warning`) and Last Updated rows. Bottom pinned `KazmoButton.primary` (Contact support).
  - `force-update`: Same top as `maintenance` with `r20` inner box + upload icon, `16 px` + `KazmoCard(padded: 16, maxWidth: 300)` showing `oldVersion → newVersion` (`accent` bold), `16 px` + bullet list of release highlights (`check` icon + `Caption`), bottom pinned `KazmoButton.primary` (`Update now`).
- **Definition of Done:** All 9 screens compile, preserve all existing auth/OTP/form controllers and Cubit bindings, pass light/dark + AR/EN widget tests, use zero hardcoded strings, and pass `format`/`analyze`/`test`.
- **Prerequisites:** Blocks 1A and 1B merged.
- **Must NOT do:** Do not change auth Cubits, OTP verification logic, route guards, or `app_router.dart` redirects.

---

### Block 3 — Home & Discovery (5 Screens + Shell Nav)

- **Goal:** Wire `KazmoBottomNavigation` into `MainScreen` and reskin Home, Search, Lounge Details, Room Details, and Reviews with all loading/empty/error/offline/closed/filter states.
- **Exact files to create or change:**
  - Change: `lib/features/main/presentation/main_screen.dart`
  - Change: `lib/features/home/presentation/home_screen.dart` (and its `widgets/` as needed)
  - Change: `lib/features/search/presentation/search_screen.dart` (and its `widgets/`)
  - Change: `lib/features/lounge_details/presentation/lounge_details/lounge_details_screen.dart`
  - Change: `lib/features/lounge_details/presentation/lounge_details/room_details_screen.dart`
  - Change: `lib/features/lounge_details/presentation/reviews/all_reviews_screen.dart`
  - Create (local): `lib/features/home/presentation/widgets/kazmo_live_banner.dart`, `lib/features/home/presentation/widgets/kazmo_category_card.dart`, `lib/features/lounge_details/presentation/widgets/kazmo_date_strip.dart`, `lib/features/lounge_details/presentation/widgets/kazmo_room_card.dart`
- **Screens & components covered:**
  - Screens: `home` (`loading`, `error`, `offline`), `search` (`loading`, `empty`, `error`, `filter`), `lounge-details` (`loading`, `error`, `closed`), `room-details` (`booked`), `reviews` (`loading`, `empty`, `error`).
  - Components: `KazmoBottomNavigation`, `KazmoAppBar`, `KazmoHeroOverlayButton`, `KazmoSearchField`, `KazmoChip`, `KazmoSegmentedControl`, `KazmoLoungeCard`, `KazmoSearchLoungeCard`, `KazmoStatusPill`, `KazmoMoneyDisplay`, `KazmoFooterBar`, `KazmoCard`, `KazmoSheet`, `KazmoToggle`, `KazmoStepper`, `KazmoAlert`, `KazmoProgressBar`, `KazmoAvatar`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton` (`home`, `list`), plus local `KazmoLiveBanner`, `KazmoCategoryCard`, `KazmoDateStrip`, `KazmoRoomCard`.
- **Tokens allowed:** Block 1A–1C tokens.
- **Exact screen layouts (words & numbers):**
  - `main_screen.dart`: Floating `KazmoBottomNavigation` (`home`, `bookings`, `profile`) with `100 px` scroll clearance on child tabs. No back buttons on root tabs.
  - `home`: `loading` → `KazmoSkeleton(home)`; `error` → `KazmoAppBar(back: false)` + `KazmoErrorState(onRetry)`; `offline` → `KazmoAlert(warning)` at top (`12 px` top padding) with compact Retry button above cached content. Main scroll (`16 px` padding): Header row (`Heading 20/28/700` greeting + `Caption` pin/location on start; `34 px` `r999` `surface`+`border` points pill with `warning` star + `36 px` `KazmoAvatar.purple` on end). `12 px` below: `KazmoSearchField` (`44 h`) + `8 px` + `44×44` `r12` notification icon button (48 hit target). `12 px` below: horizontal city `KazmoChip` row (`8 px` gap). When active session exists: `12 px` below, `KazmoLiveBanner` (`live` bg, `r16`, `12 v / 16 h`, `40×40` white-bordered ring icon + `LIVE NOW` overline + `success` 5 px dot + title + remaining time + `30 px` white pill CTA). `16 px` below: section header + 2-column `KazmoCategoryCard` grid (`78 px` height, `r16`, photo + dark bottom gradient, top-start `darkSoft` pill, bottom label). `16 px` below: section header + `KazmoSegmentedControl` (`32 px` canonical segment height, not 36) + `12 px` + 2-column `KazmoLoungeCard` grid (`12 px` gap).
  - `search`: Top bar (`16 px` top/h): `38×38` back button (48 hit target) + `KazmoSearchField` (`44 h`) + `44×44` `r12` `accent` filter button (`8 px` gap). `12 px` below: horizontal sort/filter `KazmoChip` row. `16 px` below: Results header + count. Body: `KazmoSkeleton(list)` / `KazmoEmptyState(Clear filters)` / `KazmoErrorState` / vertical list of `KazmoSearchLoungeCard` (`12 px` gap). Filter button opens `KazmoSheet` with City chips, Activity chips, Distance `KazmoSegmentedControl`, Open-now `KazmoToggle.switch`, and sticky `KazmoButton.primary` (`Show N results`).
  - `lounge-details`: `loading` → `236 px` skeleton + `KazmoSkeleton(list, rows: 2)`; `error` → `KazmoAppBar` + `KazmoErrorState`. Default: `224 px` photo hero with dark bottom gradient (`0.16→0.12→0.88`), top row `KazmoHeroOverlayButton` back + share + heart, bottom overline + `Heading 20/28/700` white name + hours/rating row. Below (`16 px` h, `108 px` bottom clearance): if `closed`, `KazmoAlert(warning)` banner; if offer exists, `KazmoAlert(warning)` offer banner inside `KazmoCard(tight)`; `KazmoCard(padded)` with 3 `info-row`s (About, Plan visit + Directions CTA, Payment options); wrapped `28 px` `r999` amenity pills (`surface` + `1 px border`); `Select date` header + `KazmoDateStrip` (5 equal-width `r12` chips, `surface`/`borderControl`, `accent` when active); `Rooms and stations` header + category `KazmoChip`s + vertical list of `KazmoRoomCard` (`r16`, `12 px` pad, `78×78 r12` thumb, `Title 16/22/600` name, `Caption` type/capacity, `Price 18/24/700 accent` + status pill/Select CTA; `2 px accent` border when selected; 55% opacity when booked). Sticky `KazmoFooterBar`: `"Starts at"` + `Price 18/24/700` + `Continue to booking` button.
  - `room-details`: `210 px` photo hero with back/heart/share overlay buttons + bottom photo-count & availability `darkSoft` pills. Body (`16 px` h, `108 px` bottom clearance): `KazmoCard(padded)` with overline, `Heading`, `Price 18/24/700 accent`, 3 neutral pills, divider, 2×2 `surfaceSubtle` `r16` `12 px`-padded spec tiles; `Play mode` `KazmoSegmentedControl`; `KazmoCard(padded)` with Players & Extra controllers `KazmoStepper` rows separated by divider; Included amenity pills; `KazmoCard(subtle)` pricing disclaimer. Sticky `KazmoFooterBar`: estimated price + `Select room` primary button (or `booked` state: `"Next slot"` + time + disabled secondary button).
  - `reviews`: `KazmoAppBar` with lounge subline. `loading` → `KazmoSkeleton(list, rows: 2)`; `empty` → `KazmoEmptyState`; `error` → `KazmoErrorState`. Default (`12 px` gap): rating summary `KazmoCard(padded)` (`Display 28/36/700` score, 5 stars, count, `KazmoStatusPill.success` verified, divider, 5-to-1 `KazmoProgressBar` rows); review cards (`KazmoAvatar(32, soft)` + name + date + stars + `Body` + `Completed session` neutral pill); bottom `KazmoCard(subtle)` trust note.
- **Definition of Done:** All 5 screens + `MainScreen` render all listed states in AR/EN and light/dark; pull-to-refresh preserved; zero hardcoded strings; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B, 1C merged.
- **Must NOT do:** Do not change search debouncing, PostGIS queries, favorites Cubit, or room-selection state logic.

---

### Block 4 — Booking & Payment (6 Screens)

- **Goal:** Reskin Booking, Checkout, Transfer Sheet, Booking Pending, Booking Rejected, and Booking Confirmed while preserving every pricing, hold-timer, and payment-proof business rule.
- **Exact files to create or change:**
  - Change: `lib/features/booking/presentation/booking_screen.dart` (and its `widgets/`)
  - Change: `lib/features/checkout/presentation/checkout_screen.dart` (and its `widgets/`)
  - Change: `lib/art_core/widgets/bottom_sheets/manual_payment_bottom_sheet.dart`
  - Change: `lib/art_core/widgets/bottom_sheets/payment_method_selector_row.dart`
  - Change/Verify: booking pending, rejected, and confirmed views under `lib/features/checkout/presentation/` or `lib/features/booking/presentation/` (exact existing view files only; do not invent new routes).
- **Screens & components covered:**
  - Screens: `booking` (`availability-all`, `availability-one`, `loading`, `no-slots`, `price-changed`), `checkout` (`loading`, `error`, `hold-expired`, `leave`, `tax`, `voucher`), `transfer-sheet` (`attached`, `invalid`), `booking-pending`, `booking-rejected`, `booking-confirmed` (`pending`, `upload-failed`).
  - Components: `KazmoAppBar`, `KazmoChip`, `KazmoStatusPill`, `KazmoMoneyDisplay`, `KazmoSummaryRow`, `KazmoFooterBar`, `KazmoButton`, `KazmoCard`, `KazmoTextField`, `KazmoSheet`, `KazmoDialog`, `KazmoSegmentedControl`, `KazmoToggle` (radio), `KazmoCountdownBanner`, `KazmoUploadBox`, `KazmoTimeline`, `KazmoAlert`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton`, plus local `TimeSlotGrid` (`booking`), `KazmoPaymentMethodCard` (`checkout`), `KazmoQRCode` (`booking-confirmed`).
- **Tokens allowed:** Block 1A–1B tokens + `#E60000` (Vodafone Cash badge only).
- **Exact screen layouts (words & numbers):**
  - `booking`: `KazmoAppBar` (`Book <room>`). `loading` → `KazmoSkeleton(page)`. Default (`16 px` h, `108 px` bottom): Step overline + `Heading 20/28/700` + date `KazmoStatusPill.accent`; room chips row (`VIP 1` active + `Add a room`); `KazmoCard(padded)` Duration section with chips (`1h`, `2h`, `3h`, `Open time`) where unbookable durations are `KazmoChip.disabled` + inline `Caption ink2` reason below (never hidden); `KazmoCard(padded)` Room activity chips + Play mode chips; `Select time` header + period filter chips + 3-column `TimeSlotGrid` (`40 px` visual height / 48 hit target, `r12`, `8 px` gap, `surfaceSubtle` default / `accent` active / line-through `inkMuted` `border` disabled) OR `KazmoEmptyState(Join waitlist)` on `no-slots`; `KazmoCard(subtle)` editable session summary. Sticky `KazmoFooterBar`: `"Estimated total"` + `KazmoMoneyDisplay.discountPair` (`18/24/700` canonical) + `Continue` button (disabled on `no-slots`) + 10-min hold caption. `price-changed` opens `KazmoSheet` with warning icon, old vs. new price explanation, difference card, and side-by-side `Go back` / `Accept price` buttons.
  - `checkout`: `KazmoAppBar` (`Order summary`). `loading` → `74 px` + `190 px` + 1-row list skeleton; `error` → `KazmoErrorState`. Default (`16 px` h, `108 px` bottom): `KazmoCountdownBanner` (switches to `expired` when timer hits `00:00`); `KazmoCard(flush)` summary card (header: lounge/room + `warning` status pill + 4 neutral fact pills; body: `KazmoSummaryRow` for base price, discount in `success`, conditional tax row ONLY when `tax > 0`, and `total` row at `18/24/700`); `KazmoCard(padded)` voucher box with **56 px** `KazmoTextField` (canonical, not 42) + `KazmoButton.soft` (`Apply`) + `"View"` saved-coupons CTA; `Payment method` list of `KazmoPaymentMethodCard`s (`r16`, `12 px` pad, `38×38 r12` logo badge, title/subtitle, `KazmoToggle.radio`; `2 px accent` border + `accentSoft` fill when selected); `KazmoAlert(warning)` late-arrival policy note; encryption caption. Sticky `KazmoFooterBar`: total (`18/24/700`) + hold countdown on top line, full-width `KazmoButton.primary` below (disabled when expired). `leave` opens `KazmoDialog(warning)` (`Stay and pay` / `Leave`); `voucher` opens `KazmoSheet` with voucher preview + code + total-after-coupon + `Apply coupon`.
  - `transfer-sheet`: **Bottom-anchored `KazmoSheet` (`maxHeight: 90%`, `r20` top — canonical, not top-anchored)** with eyebrow `"STEP 2 OF 2"` + `"Payment instructions"`. Body: `KazmoCountdownBanner`; `KazmoSegmentedControl` (`Vodafone Cash` / `InstaPay`); `KazmoCard(subtle)` recipient number + `Copy` `KazmoChip.accentSoft` + dashed divider + `KazmoMoneyDisplay.discountPair`; disclaimer caption; 2 `KazmoTextField`s (`56 px`: sender wallet/account with inline error on `invalid`, transaction reference with helper); `KazmoUploadBox` (`attached` switches to `success` border/bg + filename; unattached shows Camera + Gallery compact buttons); row of `48 px` canonical `KazmoButton.secondary` (WhatsApp) + `KazmoButton.primary` (Submit proof); review disclaimer caption.
  - `booking-pending` & `booking-rejected`: `KazmoAppBar` (`Booking status`). Top `KazmoAlert` (`warning` pending / `danger` rejected); on rejected, `KazmoCard` (`dangerSoft` + 24% `danger` border) with `REJECTION REASON` overline + reason + timestamp; `KazmoCard(padded)` booking summary (lounge/room + status pill + 3-col `meta-grid` Date/Time/Duration + divider + `KazmoSummaryRow`s + proof timestamp); `KazmoCard(padded)` with `KazmoTimeline` (3 steps: submitted `done`, review `current`/`rejected`, confirmation `locked`); `KazmoAlert(warning)` no-QR-until-confirmed policy note. Sticky `KazmoFooterBar`: primary CTA (`Back to my bookings` on pending / `Upload new proof` on rejected) + inline secondary link (`Refresh status` / `Back to my bookings`).
  - `booking-confirmed`: Blurred/dimmed summary backdrop + `KazmoDialog`: confirmed uses `success` icon, `CONFIRMED` pill + LTR booking code (`BK-1001#`), `148×148` white `r16` `1 px border` QR box (`12 px` pad), arrival hint, slot row, stacked `View my bookings` + `Close`. `pending` and `upload-failed` variants use `warning` icon, `PENDING REVIEW` pill, explicit `"No QR or booking code before the lounge confirms"` text, and zero QR widget.
- **Definition of Done:** All 6 screens & states match exact layout/tokens; tax row hidden when `tax == 0`; unavailable durations shown disabled with reason; no QR rendered in `pending`/`rejected`/`upload-failed`; transfer sheet is bottom-anchored 90%; voucher field is 56 px; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B merged.
- **Must NOT do:** Do not recalculate prices, discounts, or taxes in UI; do not alter checkout hold/reconciliation Cubits; do not invent an `open_time_hourly_rate` value.

---

### Block 5 — Active Session & My Bookings (2 Screens)

- **Goal:** Reskin the two highest-density operational screens (Active Session and My Bookings) with all sheets, dialogs, and state families.
- **Exact files to create or change:**
  - Change: `lib/features/active_session/presentation/active_session_screen.dart` (and its `widgets/`)
  - Change: `lib/features/my_bookings/presentation/my_bookings_screen.dart` (and its `widgets/`)
  - Create (local): `lib/features/active_session/presentation/widgets/kazmo_progress_ring.dart`
  - Create (shared): `lib/art_core/widgets/cards/kazmo_meta_grid.dart` (reused by `my-bookings`, `booking-pending`, `booking-rejected`)
- **Screens & components covered:**
  - Screens: `active-session` (`loading`, `error`, `extend`, `extras`, `staff`), `my-bookings` (`loading`, `empty`, `error`, `cancel`).
  - Components: `KazmoAppBar`, `KazmoBottomNavigation`, `KazmoTabs`, `KazmoStatusPill`, `KazmoMoneyDisplay`, `KazmoSummaryRow`, `KazmoCard`, `KazmoButton`, `KazmoSheet`, `KazmoDialog`, `KazmoToggle` (radio), `KazmoStepper`, `KazmoAlert`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton`, `KazmoMetaGrid`, local `KazmoProgressRing`.
- **Tokens allowed:** Block 1A–1B tokens.
- **Exact screen layouts (words & numbers):**
  - `active-session`: `KazmoAppBar` (`Active session`, end `KazmoStatusPill.success` with green dot `LIVE`). `loading` → centered skeleton/status block; `error` → `KazmoErrorState`. Default (`16 px` h): centered `KazmoProgressRing` (`196×196` circle, `12 px` ring thickness, `accent` progress arc on `surfaceSubtle` track, inner `surface` circle showing `REMAINING` overline + `Timer 28/36/700` LTR `HH:MM:SS` + `Est. cost` caption with `accent` amount); `16 px` below: lounge/room/session-ID `KazmoCard(padded)` with `38×38` `accentSoft` icon + `VIP` neutral pill; `12 px` below: full-width `KazmoButton.primary` (`Extend time`); `8 px` below: 2-column action tiles (`KazmoCard(tight: 12)` with `34×34 r12` `warningSoft` bell / `accentSoft` coffee icon + title + caption); `12 px` below: `KazmoCard(padded)` Billing breakdown (`KazmoSummaryRow`s for base, extra time, controllers, canteen + `total` row at `18/24/700` + cashier disclaimer caption). Overlays: `extend` → `KazmoSheet` with duration radio cards (each showing server-supplied struck original + discounted price) + `Confirm extension`; `extras` → `KazmoSheet` with canteen item rows + `KazmoStepper` + `Add to order`; `staff` → `KazmoDialog(success, bell icon)`.
  - `my-bookings`: `KazmoAppBar(back: false)` (`My bookings`, end `38×38` filter icon button with 48 hit target) + `16 px` h `KazmoTabs` (`Upcoming`, `Past`, `Cancelled`). `loading` → `KazmoSkeleton(list, rows: 2)`; `empty` → `KazmoEmptyState(Find a lounge)`; `error` → `KazmoErrorState`. Default (`16 px` h, `100 px` nav clearance): `KazmoCard(padded: 16)` booking card containing lounge name + location + booking `KazmoStatusPill` (`warning`/`success`/etc.); `8 px` below: separate payment-status + payment-method `KazmoStatusPill` row (never merged); `12 px` below: `KazmoMetaGrid` (3-column `surfaceSubtle` `r12` `1 px border` strip: Date / Time / Setup); `12 px` below: status `KazmoAlert(warning)` + `8 px` + late-arrival `KazmoAlert(neutral)`; `12 px` below: equal-width row of `KazmoButton.secondary` (`Directions`, `40 px` compact) + `KazmoButton.dangerOutline` (`Cancel`, `40 px` compact); centered `"Booking and payment details"` link. `cancel` opens `KazmoDialog(warning)` with permanent-cancellation explanation and stacked `Keep booking` (`secondary`) + `Cancel booking` (`danger`).
- **Definition of Done:** Active session timer ring, extend/extras sheets, staff dialog, and my-bookings tabs + separate booking/payment pills + cancel dialog all render cleanly in AR/EN and light/dark; Realtime subscriptions and Cubit logic untouched; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B merged.
- **Must NOT do:** Do not touch Supabase Realtime channel lifecycle, active session polling, or cancellation RPC logic.

---

### Block 6 — Tournaments (4 Screens)

- **Goal:** Reskin Tournaments Feed, Tournament Details, Tournament Match, and Tournament History with all sheets, dialogs, and states.
- **Exact files to create or change:**
  - Change: `lib/features/tournaments/presentation/tournaments_feed/tournaments_feed_screen.dart`
  - Change: `lib/features/tournaments/presentation/tournament_details/tournament_details_screen.dart`
  - Change: `lib/features/tournaments/presentation/live_match/tournament_match_screen.dart`
  - Change: `lib/features/tournaments/presentation/history/tournament_history_screen.dart`
  - Create (local): `lib/features/tournaments/presentation/widgets/kazmo_tournament_card.dart`, `lib/features/tournaments/presentation/widgets/kazmo_match_scoreboard.dart`
- **Screens & components covered:**
  - Screens: `tournaments` (`loading`, `empty`, `error`, `filter`), `tournament-details` (`loading`, `error`, `payment`, `withdraw`), `tournament-match` (`loading`, `error`, `submitted`, `dispute`), `tournament-history` (`loading`, `empty`, `error`).
  - Components: `KazmoAppBar`, `KazmoHeroOverlayButton`, `KazmoSearchField` (`44 px` canonical, not 46), `KazmoChip`, `KazmoSegmentedControl`, `KazmoStatTile` (`standard` + `darkTranslucent`), `KazmoStatusPill`, `KazmoMoneyDisplay`, `KazmoFooterBar`, `KazmoCard`, `KazmoButton`, `KazmoSheet`, `KazmoDialog`, `KazmoUploadBox`, `KazmoCountdownBanner`, `KazmoProgressBar`, `KazmoAvatar`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton`, local `KazmoTournamentCard`, `KazmoMatchScoreboard`.
- **Tokens allowed:** Block 1A–1C tokens.
- **Exact screen layouts (words & numbers):**
  - `tournaments`: `KazmoAppBar` (`Tournaments`, end Filter + History `38×38` icon buttons with 48 hit targets). `16 px` h: `KazmoSearchField` (`44 px` canonical) + `12 px` + status `KazmoChip` row + `12 px` + section header. Body: `KazmoSkeleton(list, rows: 2)` / `KazmoEmptyState` / `KazmoErrorState` / `KazmoTournamentCard` (`r16`, `live` dark surface with 28% bg image + dark scrim, `16 px` pad: top `darkSoft` status + area pills; game overline + `Heading` white title + venue/date caption + right-aligned `warning` prize figure; slots `10 / 16` + `KazmoProgressBar`; bottom entry fee + `KazmoButton.primary(compact: true)` `Register now`), `KazmoCard(subtle)` registration note, and Past tournaments section (`62%` opacity cards with `ENDED` neutral pill). `filter` opens `KazmoSheet` with Game + Status chip rows + `Apply filters`.
  - `tournament-details`: `loading` → `250 px` skeleton + `KazmoSkeleton(list, rows: 2)`; `error` → `KazmoAppBar` + `KazmoErrorState`. Default: `live` hero (`r24` bottom corners, `16 px` pad) with top `KazmoHeroOverlayButton` back + status `darkSoft` pill + share button, game/format overline, white `Heading` title, venue/date row, and 3-column `KazmoStatTile(darkTranslucent)` row (Prize, Entry, Players). Body (`16 px` h, `108 px` bottom): `KazmoSegmentedControl` (`Overview`, `Bracket`, `Prizes`); `KazmoCard(padded)` with 4 `info-row`s (Game, Lounge + Directions, Date, Entry fee + Paid pill); Players section card with overlapping `32 px` `KazmoAvatar` stack (`-7 px` overlap, `2 px surface` border) + `KazmoProgressBar` + deadline caption; `KazmoCard(subtle)` 30-min check-in rule. Sticky `KazmoFooterBar`: Entry fee (`18/24/700`) + `Register for tournament`. `payment` opens `KazmoSheet` with `KazmoCountdownBanner`, `KazmoCard(subtle)` transfer details, `KazmoUploadBox`, and `Submit registration`. `withdraw` opens `KazmoDialog(warning)` (`Stay registered` / `Withdraw`).
  - `tournament-match`: `KazmoAppBar` (`Round 1`, end `KazmoStatusPill.danger` with red dot `LIVE`). `loading` → centered loading block; `error` → `KazmoErrorState`. Default (`16 px` h): device/room `KazmoCard(padded)` with `CHECKED IN` success pill; `KazmoMatchScoreboard` (`live` bg, `r16`, `16 px` pad, `MATCH DETAILS` overline, 3-col grid: Player 1 `KazmoAvatar` + name + status / `Display 28/36/700` `2 : 1` + `CURRENT SCORE` / Player 2, bottom `Best of 3` caption); `KazmoCard(padded)` Submit result card with 2 equal-width `44 px` `r12` result-option cards (`I won` / `I lost`, `2 px accent` + `accentSoft` when active), `KazmoUploadBox` (with Camera/Gallery), `KazmoButton.primary` (`Submit result`), and `KazmoButton.dangerOutline` (`Dispute result`, `48 px` canonical or `40 px` compact). `submitted` opens `KazmoDialog(success)`; `dispute` opens `KazmoSheet` with multiline `KazmoTextField` + `KazmoUploadBox` + `KazmoButton.danger`.
  - `tournament-history`: `KazmoAppBar` (`Tournament history`). `loading` / `empty` / `error` standard states. Default: 3-column `KazmoStatTile(standard)` row (Total `accent`, Completed, Confirmed), month section header, tournament cards (status pill + date, `42×42` `warningSoft` trophy icon + title/lounge, dashed divider, Payment status row, View bracket link) + ended cards at 60% opacity.
- **Definition of Done:** All 4 screens & states render cleanly; tournament search is `44 px`; `KazmoUploadBox` is reused on both `tournament-details` payment and `tournament-match`; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B, 1C merged.
- **Must NOT do:** Do not invent new Bracket or Prizes tab data structures; keep existing Bracket/Prizes widgets styled with Block 1A–1C tokens.

---

### Block 7 — Profile, Loyalty & Vouchers (6 Screens)

- **Goal:** Reskin Profile, Edit Profile, Favorites, Redeem Points, Points History, and My Vouchers using Block 1A–1C components.
- **Exact files to create or change:**
  - Change: `lib/features/profile/presentation/profile/profile_screen.dart`
  - Change: `lib/features/profile/presentation/edit_profile/edit_profile_screen.dart`
  - Change: `lib/features/favorites/presentation/favorites_screen.dart`
  - Change: `lib/features/profile/presentation/profile/redeem_points_screen.dart`
  - Change: `lib/features/profile/presentation/profile/points_history_screen.dart`
  - Change: `lib/features/profile/presentation/profile/my_vouchers_screen.dart`
  - Create (local): `lib/features/profile/presentation/widgets/kazmo_share_card.dart`, `lib/features/profile/presentation/widgets/kazmo_reward_option.dart`, `lib/features/profile/presentation/widgets/kazmo_ticket_card.dart`
- **Screens & components covered:**
  - Screens: `profile` (`loading`, `error`, `logout`), `edit-profile`, `favorites` (`loading`, `empty`, `error`), `redeem-points` (`loading`, `no-rewards`, `success`), `points-history` (`loading`, `empty`, `error`), `my-vouchers` (`loading`, `empty`, `error`).
  - Components: `KazmoAppBar`, `KazmoBottomNavigation`, `KazmoAvatar`, `KazmoTierCard`, `KazmoListRow`, `KazmoCard`, `KazmoButton`, `KazmoTextField`, `KazmoChip`, `KazmoSegmentedControl`, `KazmoStatusPill`, `KazmoLoungeCard`, `KazmoProgressBar`, `KazmoDialog`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton` (`profile`, `list`, `ticket`), local `KazmoShareCard`, `KazmoRewardOption`, `KazmoTicketCard`.
- **Tokens allowed:** Block 1A–1C tokens.
- **Exact screen layouts (words & numbers):**
  - `profile`: `loading` → `KazmoSkeleton(profile)`; `error` → `KazmoAppBar(back: false)` + `KazmoErrorState`. Default (`16 px` pad, `100 px` nav clearance): header row (`58 px` `KazmoAvatar.purple` + `Heading` name + LTR phone + tier `KazmoStatusPill.accent` + member-since caption; end `38×38` edit button with 48 hit target); `16 px` below: `KazmoTierCard(full)`; `12 px` below: `KazmoShareCard` (`KazmoCard(padded: 16)`: `36×36` `accentSoft` gift icon + Invite friends + `+200 pts` caption + `0 invited` pill; `40 px` `r12` `surfaceSubtle` dashed `borderStrong` referral code plate with Copy; `48 px` canonical `KazmoButton.primary` `Share link`); `16 px` below: `Your activity` `KazmoCard(padded: 0 12)` group of 3 `KazmoListRow`s (Tournaments, Tournament history, Favourites); `16 px` below: `Rewards & support` group of 4 `KazmoListRow`s (Redeem & rewards, Settings & notifications, Help & support, Log out in `danger` with `chevron: false`). `logout` opens `KazmoDialog(warning)` (`Stay` / `Log out`).
  - `edit-profile`: `KazmoAppBar` (`Edit profile`). Centered `KazmoAvatar(size: 62, tone: purple)` with `26×26` `accent` camera badge + `Change photo` `KazmoChip.accentSoft`. `KazmoCard(padded: 16)` with Full name, Phone, Email `KazmoTextField`s (`56 px`), GPS City field + `KazmoButton.soft` (`48 px` canonical, not 52) `Update`, and `KazmoButton.primary` (`Save changes`). Below (`12 px`): `KazmoCard(padded: 16)` tinted `danger` border with Delete account title, warning caption, and `KazmoButton.dangerOutline` (`48 px` canonical, gated by `KazmoDialog(danger)`).
  - `favorites`: `KazmoAppBar` (`Favourites`, end count hidden on `loading`/`error`). `loading` → 2×2 `skel-card` grid; `empty` → `KazmoEmptyState(Discover lounges)`; `error` → `KazmoErrorState`; default → 2-column `KazmoLoungeCard` grid (`12 px` gap).
  - `redeem-points`: `KazmoAppBar` (`Points & loyalty`). `loading` → `KazmoSkeleton(list, rows: 3)`; `no-rewards` → `KazmoEmptyState(noAction)`. Default: `KazmoTierCard(compact)`, `Points missions` card (flag icon + progress + `KazmoProgressBar`), `Redeem points` stack of `KazmoRewardOption` cards (`KazmoCard(padded: 16)`: 100% opacity if affordable / 65% if not, icon + title/desc + cost pill + `KazmoButton.soft(compact: 40)` `Redeem` or disabled `Need X pts`), bottom `KazmoCard(subtle)` referral strip. `success` opens `KazmoDialog(success, gift icon)` with dashed `code-plate` (`Price 18/24/700 accent` LTR code + copy icon), expiry + `ACTIVE` pill, divider, `KazmoSummaryRow`s (Points spent, Balance after), stacked `Copy code` + `View my rewards`.
  - `points-history`: `KazmoAppBar` (`Points history`). Standard `loading`/`empty`/`error`. Default: `KazmoCard(dark)` balance banner (`Timer 28/36/700` + `points` `darkSoft` pill), filter `KazmoChip`s (`All`, `Earned`, `Redeemed`), transaction cards (`38×38` `successSoft`/`warningSoft` icon + title/date + `Price 18/24/700` signed amount), `KazmoButton.secondary` (`48 px` canonical) `Load more`.
  - `my-vouchers`: `KazmoAppBar` (`My rewards`) + `16 px` h `KazmoSegmentedControl` (`Available (N)`, `Used`, `Expired`). `loading` → `KazmoSkeleton(ticket)`; `empty` → `KazmoEmptyState(Redeem points)`; `error` → `KazmoErrorState`. Default: `KazmoTicketCard` (`r16`, `1 px border`, `surface`, side `16×16` `canvas` cutouts at `72 px` top; top `12 v / 16 h` with status pill, days-left caption, `44×44` `accentSoft` ticket icon, `Heading 20/28/700` value + subtitle; dashed top-bordered stub `12 v / 16 h` with `CODE` overline + LTR code + compact `Copy` chip), `KazmoCard(subtle)` single-use policy note, and `Expiring soon` cards (55% opacity, real server voucher values only).
- **Definition of Done:** All 6 screens & states render cleanly in AR/EN and light/dark; delete-account and logout actions are gated by `KazmoDialog`; zero hardcoded strings or `0 EGP` dummy data; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B, 1C merged.
- **Must NOT do:** Do not modify loyalty redemption RPCs, referral code generation, or account deletion Cubits.

---

### Block 8 — Notifications, Settings, Legal & Support (4 Screens)

- **Goal:** Reskin Notifications, Notification Settings, Terms, and Help & Support with all error/empty/loading/saving/sent states.
- **Exact files to create or change:**
  - Change: `lib/features/notifications/presentation/notifications_screen.dart`
  - Change: `lib/features/profile/presentation/settings/notification_settings_screen.dart`
  - Change: `lib/features/profile/presentation/legal/terms_and_conditions_screen.dart`
  - Change: `lib/features/profile/presentation/support/help_support_screen.dart`
- **Screens & components covered:**
  - Screens: `notifications` (`loading`, `empty`, `error`), `notification-settings` (`error`, `saving`), `terms` (`loading`, `error`), `help-support` (`sent`).
  - Components: `KazmoAppBar`, `KazmoCard`, `KazmoListRow`, `KazmoSegmentedControl`, `KazmoChip`, `KazmoToggle` (switch), `KazmoStatusPill`, `KazmoTextField`, `KazmoButton`, `KazmoAlert`, `KazmoToast`, `KazmoEmptyState`, `KazmoErrorState`, `KazmoSkeleton`, local `KazmoDocumentMeta` (`terms`).
- **Tokens allowed:** Block 1A–1B tokens.
- **Exact screen layouts (words & numbers):**
  - `notifications`: `KazmoAppBar` (`Notifications`, end `"Read all"` `accent` text button hidden on non-default states). `TODAY` overline. `loading` → `KazmoSkeleton(list, rows: 3)`; `empty` → `KazmoEmptyState(noAction)`; `error` → `KazmoErrorState`. Default: vertical stack (`8 px` gap) of `KazmoCard(padded: 16)` (`accentBorder` when unread): `38×38` `r12` icon (`accentSoft` when unread / `surfaceSubtle` read), title + timestamp row, `Caption ink2` description, and base `KazmoStatusPill.accent` (`NEW`) when unread. No tabs or segmented control.
  - `notification-settings`: `KazmoAppBar` (`Settings`). If `error`, top `KazmoAlert(danger)`. `KazmoCard(flush)` Appearance block: title/subtitle + active `KazmoStatusPill.accent` row, divider, `KazmoSegmentedControl` (`Light`, `Dark`, `System` with icons). `GENERAL` overline + `KazmoCard(flush)` with Language row (`AR`/`EN` `KazmoChip`s) and Payment methods `KazmoListRow`. `NOTIFICATIONS` overline + `KazmoCard(flush)` with 5 `KazmoListRow`s each trailing `KazmoToggle.switch` (Push, Booking updates, Offers, Tournaments, System). Bottom lock-icon sync caption. `saving` shows `KazmoToast(neutral)` (`Saving your settings…`).
  - `terms`: `KazmoAppBar` (`Terms of service`) + `16 px` h `KazmoSegmentedControl` (`Terms`, `Privacy`, `Cancellation`). `loading` → centered loading block; `error` → `KazmoErrorState`. Default (`12 px` top): `KazmoDocumentMeta` (`surfaceSubtle`, `r12`, `12 px` pad, 3-col Version / Published / Language) + `12 px` + either published legal sections (`doc-section` with `16 px` pad, `Title 16/22/600` heading, `Body 14/20 ink2` body) OR when unpublished, `KazmoCard(subtle)` info placeholder (`64×64` `accentSoft` info icon + heading + body — never displays unapproved placeholder text).
  - `help-support`: `KazmoAppBar` (`Help & support`). If `sent`, top `KazmoAlert(success)`. `KazmoCard(padded: 16)` form: section title + subtitle + issue-type selector field (`56 px` `r12` `surface` + `borderControl` + trailing `chevronDown`) + multiline `KazmoTextField` (`minHeight: 88`) + full-width `KazmoButton.primary`. `Contact us directly` `KazmoCard(padded: 0 12)` group of 3 `KazmoListRow`s (WhatsApp `success`, Phone `accent`, Email `warning`). `FAQs` `KazmoCard(flush)` accordion rows (`12 px` pad, `BodyStrong` question + `chevronUp`/`chevronDown`, expandable `Body ink2` answer). Bottom reply-time caption.
- **Definition of Done:** All 4 screens & states render cleanly in AR/EN and light/dark; `notification-settings` switches remain instant (`transition: none`); `terms` uses `KazmoSegmentedControl` (not tabs); `help-support` has no search bar; `format`/`analyze`/`test` pass.
- **Prerequisites:** Blocks 1A, 1B merged.
- **Must NOT do:** Do not invent legal/FAQ copy (keep bound to backend/localization), do not add a rich-text editor, and do not change notification preference persistence logic.

---

### Block 9 — States, Motion, Reduced Motion & Accessibility Pass

- **Goal:** Wire `AppMotionTokens` reduced-motion guards and 200 ms cap across all legacy animation sites, audit 48×48 touch targets and focus rings across all 36 screens, and close all state-family checks.
- **Exact files to create or change:**
  - Change (20 >200 ms transition sites + 5 looping sites from PR #120 Section F): `lib/art_core/widgets/animations/play_spot_entrance.dart`, `play_spot_live_pulse.dart`, `lib/art_core/widgets/canteen/canteen_category_bar.dart`, `lib/art_core/widgets/images/app_images.dart`, `lib/art_core/widgets/notifications/network_status_banner.dart`, `lib/art_core/widgets/layout/app_loader.dart`, `lib/art_core/widgets/lounge/lounge_status_badge.dart`, and feature widgets listed in PR #120 Section F (`extension_prompt_card`, `checkout_late_arrival_banner`, `home_header`, `home_lounge_section_header`, `extra_category_item`, `photo_indicator`, `space_type_selector`, `room_constants`, `loyalty_level_card`, `active_session_banner`, `booking_card`, `onboarding_screen`, `splash_screen`, `notification_settings_screen`, `my_bookings_screen`, `main_screen`).
  - Create: `test/widget/accessibility/reduced_motion_and_targets_test.dart`
- **Screens & components covered:** All 36 screens and all Block 1A–1C components across AR/EN, light/dark, loading/empty/error/offline/disabled, keyboard focus, and reduced motion.
- **Tokens allowed:** `AppMotionTokens` (`resolveDuration`, `resolveCurve`, `shouldAnimateShimmer`, `maxDuration: 200ms`), `AppElevationTokens.focusRing`.
- **Exact specification for the agent:**
  - Clamp every non-looping transition duration in the 20 PR #120 Section F files to `≤ 200 ms` via `AppMotionTokens.resolveDuration(context, ...)`.
  - Gate all 5 looping animations (`play_spot_live_pulse`, `app_loader`, `logo_widget`, `lounge_status_badge`, `active_session_banner`) and `base_shimmer` / `app_images` shimmer with `MediaQuery.disableAnimationsOf(context)` so zero motion runs under reduced motion.
  - Audit every interactive widget in Blocks 1A–8 for: (a) ≥ 48×48 logical px hit area, (b) `Semantics` label on icon-only buttons, (c) visible `focusRing` on keyboard focus, (d) zero `Text` / `ElevatedButton` / `OutlinedButton` / `TextButton` bypasses, (e) zero raw hex or off-scale radii (`6, 8, 10, 13, 14, 15, 22, 25, 30`).
  - Run a systematic **dark-mode contrast check** across `success`, `warning`, `danger`, the tinted alert and countdown backgrounds (`successSoft`, `warningSoft`, `dangerSoft`, `accentSoft`), and text rendered on dark/hero cards (`KazmoTierCard`, `KazmoTournamentCard`, `KazmoLiveBanner`, `KazmoMatchScoreboard`, lounge/room photo heroes).
- **Definition of Done:** Automated widget test verifies reduced-motion freezes all shimmers/loops, every transition constant is ≤ 200 ms, and a repo grep confirms zero raw Flutter buttons and zero unguarded `AnimationController`s on the 25 PR #120 sites. `format`, `analyze --fatal-infos`, and full `flutter test` pass.
- **Prerequisites:** Blocks 2–8 merged onto `ui/build`.
- **Must NOT do:** Do not redesign any screen layout, do not alter business logic, and do not touch dashboard code.

---

## 6. Order and Risk

### Execution Order

1. **Pre-flight (owner, before any code):** Merge PR #120 onto `ui/build` and confirm the four standing decisions recorded in Section 4: (a) unscaled logical px for new tokens, (b) `Tajawal` for both locales + `+2 px` Arabic line-height, (c) freeze the 6 unartboarded `hero-*` tokens, and (d) approve PR #120's `100/150/200 ms` motion durations.
2. **Sequential foundation:** Run **Block 1A → Block 1B → Block 1C** strictly in order. Do not start any screen block until Block 1C's gallery and tests are green on `ui/build`.
3. **Screen blocks (can be run in order or in parallel pairs after 1C):**
   - **Block 2** (Launch/Auth — low risk, validates `KazmoTextField`, `KazmoButton`, `KazmoCard`, `KazmoBrandLockup`).
   - **Block 3** (Home/Discovery — establishes `MainScreen` bottom nav + `KazmoLoungeCard` / `KazmoSearchLoungeCard`).
   - **Block 4** (Booking/Payment — highest business-rule density; run after Block 3 so room → booking → checkout flows can be verified end-to-end).
   - **Block 5** (Active Session/My Bookings — depends on `KazmoMetaGrid` shared with Block 4's pending/rejected screens).
   - **Block 6** (Tournaments), **Block 7** (Profile/Loyalty/Vouchers), **Block 8** (Notifications/Settings/Legal/Support) — independent of each other after Block 1C.
4. **Final gate:** **Block 9** (States, Motion & Accessibility) runs last, once all 36 screens are on `ui/build`.
5. **Dashboard:** Remains unscheduled until dashboard screen artboards are created and approved.

### Biggest Risks in the Sequence

1. **Starting screens before Block 1A–1B are complete (especially the 7 undocumented primitives).** `04-components/mobile.md` omitted `KazmoAlert`, `KazmoToggle`, `KazmoStepper`, `KazmoCountdownBanner`, `KazmoProgressBar`, `KazmoTimeline`, and `KazmoUploadBox`. If Block 1B skips them, weaker agents in Blocks 3–8 will invent incompatible local widgets across 15+ screens.
2. **Theme cutover regressions in Block 1A.** Repointing `PlaySpotColors` to `AppColorTokens` and dropping `cardShadow` / `accentButtonShadow` immediately changes every existing screen's contrast and surface separation. Dark-mode contrast on `success` (`#34D399`) and `warning` (`#FBBF24`) surfaces with white text will fail if not checked in Block 1A/1B.
3. **Accidental logic mutations in Block 4 (Booking/Checkout) and Block 5 (Active Session).** These screens have complex hold timers, reconciliation flows, server-authoritative pricing, and Realtime subscriptions. A weaker agent trying to "match the artboard's numbers" or re-wiring callbacks can silently break checkout or double-subscribe Realtime channels.

### Where a Mistake Is Most Expensive to Undo

- **Most expensive: Mixing ScreenUtil (`.h`/`.w`/`.r`) with unscaled logical pixels in Block 1A.** Because every downstream component and screen inherits Block 1A's sizing contract, mixing scaled and unscaled tokens creates subtle overflow and hit-target bugs across all 36 screens that can only be fixed by auditing every widget file.
- **Second most expensive: Letting Block 1A–1C drift from `AppButton`/`AppTextField` reuse.** Creating parallel `Kazmo*` wrappers instead of updating the existing `AppButton`, `AppTextField`, `AppDialog`, `AppBottomSheet`, and `PlaySpotSurfaceCard` leaves two competing widget libraries in `lib/art_core/widgets/` and violates the single-component architecture rule.
- **Third most expensive: Applying the unartboarded `hero-*` tokens to 7 cards in Block 1C/6/7.** Doing so invents an unapproved visual layer that contradicts the 320 exported artboards and requires ripping custom painters and gradients back out of 7 cards.
