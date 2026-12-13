# Mobile components

**Count:** 25 general components; 13 documented local components; `KazmoShareCard`
added as the 14th local component in the hero pass. `KazmoUploadBox` is still the one
multi-screen component not yet generalised.

**Coverage:** all 36 primary mobile screens are mapped in `mobile-coverage.md`.
No primary screen has an unrepresented visual need. State families reuse the parent
screen components. The only component gap is the two-screen `KazmoUploadBox`; the OS
camera/file picker and share sheet are platform surfaces, not board components.

**Current app widget names** (map, do not rename for consistency alone):
`AppButton`, `AppTextField`, `HomeSearchBar`, `PlaySpotStatusPill`,
`PlaySpotFilterPill`, `LoungeCard`, `SearchLoungeCard`, `AppBottomSheet`, `AppDialog`,
`AppStateView`, `StickyBottomBar`, `AppText`, `PriceWidget`, `AppOtpField`,
`LogoWidget`, `PlaySpotSurfaceCard`, `SectionHeader`.

The component spec below is copied whole from `mobile-components/mobile-components.md`.
It is the source of truth for names, variants, states, sizes, tokens, parameters and
usage. Do not edit it in the handoff copy.

---

﻿# KAZMO mobile â€” component set extracted from the board

Source: the approved board in `design/` (36 primary screens, 320 1x exports incl. states).
This is extraction, not redesign. No artboard, screen, string, number or layout was changed.

Counts below are **primary-screen counts** from the 36-screen registry. State artboards
reuse the same components and are recorded in `mobile-coverage.md`.

## 1. KazmoButton

**Name:** `KazmoButton` â€” `KazmoButtonVariant.primary | secondary | soft | ghost | danger | dangerOutline | white | icon`.
**Purpose:** Trigger one supplied action at a predictable height and radius.
**Anatomy:** Optional leading icon â†’ label â†’ optional trailing icon; block or intrinsic width.
**Variants:** primary, secondary, soft, ghost, danger, danger-outline, white, icon-only; 48 and compact 40.
**States:** default, pressed/active, focus-visible, disabled, loading; focus ring visible.
**Sizes:** 48 height / 12 radius / 16 horizontal / 8 gap / 13/16/600 label / 18 icon; compact 40 / 12 / 12.
**Tokens:** accent, accent-press, on-accent, surface, border-control, accent-soft, danger, danger-soft, ink-muted, focus ring.
**Parameters:** `label`, `onPressed`, `variant`, `icon`, `trailing`, `loading`, `disabled`, `block`, `semanticLabel`.
**Do:** use 48 as the default; keep destructive labels explicit; show loading on the owning action.
**Do not:** use a one-off height for a real action; fake an enabled permission-locked action.
**Used by:** all 36 primary screens and most state artboards (count 36).

## 2. KazmoCard

**Name:** `KazmoCard` â€” `KazmoCardVariant.padded | tight | flush | dark`.
**Purpose:** Group related content on the board's 16-radius bordered surface.
**Anatomy:** Optional image/media â†’ header â†’ body â†’ footer; 1 px border.
**Variants:** padded 16, tight 12, flush 0, dark/tier card; card with image (lounge/ticket/summary).
**States:** default; selected/dark where the screen supplies it.
**Sizes:** radius 16; border 1; padding 16/12/0; gap 8/12; no shadow in the current board.
**Tokens:** surface, border, canvas, surface-subtle, radius 16, shadow-card (currently none).
**Parameters:** `child`, `padding`, `tone`, `border`, `onTap`.
**Do:** use one card surface for grouped content; keep image cards on the 16 radius.
**Do not:** add a second shadow language; use a card for a full-screen state.
**Used by:** 28 primary screens (all except splash/onboarding/sign-up/verify OTP/complete profile/banned/maintenance/force update).

## 3. KazmoAppBar

**Name:** `KazmoAppBar` â€” root or pushed; `back` boolean.
**Purpose:** Show a screen title and one end action while giving pushed screens a back control.
**Anatomy:** Start back/blank slot â†’ centred title + optional subline â†’ end action.
**Variants:** pushed with back; root with no back; dark hero back is a separate overlay control.
**States:** default; end action enabled/disabled; no loading state.
**Sizes:** 56 height; 16 horizontal; 40 back/end slot; title 20/28/700; subline 11/16/600.
**Tokens:** surface, border, ink, ink-2, focus ring, accent.
**Parameters:** `title`, `sub`, `end`, `back`, `dark`.
**Do:** keep the back control on the inline-start side; remove it on root tabs.
**Do not:** show a back control on home/bookings/profile; put row actions in the title.
**Used by:** 22 primary screens; excludes auth/splash/onboarding/home/lounge hero/transfer/confirmed.

## 4. KazmoMoneyDisplay

**Name:** `KazmoMoneyDisplay` â€” `KazmoMoneyVariant.amount | discountPair | negative | unknown`.
**Purpose:** Display a supplied money figure without recalculating or reformatting.
**Anatomy:** Optional label â†’ figure + currency; optional struck original; optional unknown note.
**Variants:** amount, discount pair, negative, unknown; display/table/footer sizes.
**States:** default, muted/unknown; no interactive states.
**Sizes:** price 18/24/700; footer 20/24/700; display 28/36/700; currency 13/16/600; gap 6/8; tabular numerals.
**Tokens:** ink, ink-2, ink-muted, danger, success, price, display, footer-total.
**Parameters:** `amount`, `currency`, `originalAmount`, `variant`, `muted`, `unknownNote`.
**Do:** pass the exact supplied value; show both figures when a discount is applied.
**Do not:** derive a total; use a different size for the same monetary role.
**Used by:** 14 primary screens: home, search, lounge details, booking, checkout, transfer, pending, rejected, confirmed, active session, my bookings, vouchers, points, tournaments.

## 5. KazmoStatusPill

**Name:** `KazmoStatusPill` â€” `KazmoStatusTone.neutral | accent | success | warning | danger | live | dark`.
**Purpose:** Render a compact state or badge with an optional dot.
**Anatomy:** optional 5 px dot â†’ label; optional icon.
**Variants:** booking, payment, payout, generic badge; with/without dot; dark-soft.
**States:** default only; not interactive. 
**Sizes:** min-height 24; radius 999; padding 4/8; gap 4; label 11/14/600; dot 5.
**Tokens:** surface-subtle, accent-soft, success-soft, warning-soft, danger-soft, live, ink-2, on-accent.
**Parameters:** `label`, `tone`, `dot`, `icon`, `darkSoft`.
**Do:** keep booking and payment states separate; use data-bound statuses.
**Do not:** use a pill for a filter chip; put a count that is not loaded.
**Used by:** 17 primary screens (home, search, lounge, booking, checkout, transfer, pending, rejected, confirmed, active, my bookings, vouchers, points, tournaments, match, history, notifications).

## 6. KazmoEmptyState

**Name:** `KazmoEmptyState` â€” `KazmoEmptyVariant.action | noAction`.
**Purpose:** Explain an empty collection with one optional action.
**Anatomy:** 64 icon â†’ 20 title â†’ 14 body â†’ optional action.
**Variants:** with action, no action; light/dark.
**States:** default; action button has button states; permission-locked is represented by no action.
**Sizes:** padding 32/16; icon 64; title 20/28/700; body 14/20/400 max 300; gap 8.
**Tokens:** surface-subtle, accent-soft, ink-2, button tokens.
**Parameters:** `title`, `description`, `actionLabel`, `onAction`, `icon`.
**Do:** keep one action; use no action when the role cannot create.
**Do not:** use an error glyph; show a create CTA without permission.
**Used by:** 10 primary screens (favorites, search, my bookings, vouchers, notifications, rewards, tournaments, history, terms empty/error neighbours, help).

## 7. KazmoErrorState

**Name:** `KazmoErrorState` â€” load failure with retry.
**Purpose:** State what could not be loaded and offer retry in the colloquial pattern.
**Anatomy:** 64 danger icon â†’ 20 title â†’ 14 body â†’ optional retry.
**Variants:** with retry, without; the board uses retry except forced gates.
**States:** default, retrying; button states.
**Sizes:** padding 32/16; icon 64; title 20/28/700; body 14/20/400; gap 8.
**Tokens:** danger-soft, danger, ink-2, button tokens.
**Parameters:** `title`, `description`, `onRetry`, `showRetry`.
**Do:** use `Ù…Ø´ Ù‚Ø§Ø¯Ø±ÙŠÙ† Ù†Ø¬ÙŠØ¨ X` / `Ù…Ø´ Ù‚Ø§Ø¯Ø±ÙŠÙ† Ù†ÙØªØ­ X` in Arabic.
**Do not:** use an empty state for a failed load; invent a cause.
**Used by:** 12 primary screens and their error states (home, search, lounge, favorites, my bookings, points, vouchers, notifications, tournaments, detail, match, history).

## 8. KazmoSkeleton

**Name:** `KazmoSkeleton` â€” `KazmoSkeletonVariant.page | list | home | profile | ticket`.
**Purpose:** Occupy the structure of a loading screen.
**Anatomy:** Header skeleton (where the loaded screen has one) â†’ content rows/cards â†’ optional rows.
**Variants:** page, list, home header/search, profile, ticket, table-like rows.
**States:** static; no shimmer in the board.
**Sizes:** card 16 radius; rows 8; line height 10/12; profile header 58; skeleton spacing on 4/8/12/16.
**Tokens:** skeleton, surface-subtle, border.
**Parameters:** `variant`, `rows`, `header`, `animate`.
**Do:** keep the loaded header/search in place; match final boxes.
**Do not:** replace a shaped content skeleton with a spinner.
**Used by:** 13 primary screens and state artboards (home, search, lounge, booking, checkout, favorites, rewards, points, vouchers, notifications, profile, tournaments, history).

## 9. KazmoTextField

**Name:** `KazmoTextField` â€” `KazmoFieldVariant.plain | icon | multiline | error`.
**Purpose:** Capture a value with label, helper and error.
**Anatomy:** Label/required â†’ 56 input â†’ prefix/suffix â†’ helper/error.
**Variants:** plain, icon, multiline, error.
**States:** default, focus, filled, error, disabled, helper.
**Sizes:** 56 height / 12 radius / 16 horizontal / 8 gap / label 13/16/600 / input 14/20/400 / helper 11/16.
**Tokens:** surface, border-control, accent, accent-soft, danger, danger-soft, ink, ink-muted.
**Parameters:** `label`, `value`, `onChanged`, `icon`, `trailing`, `error`, `hint`, `required`, `maxLines`.
**Do:** keep labels outside; keep the focus ring.
**Do not:** use placeholder as the only label; use 42 px for a field.
**Used by:** 8 primary screens (sign-in, sign-up, complete profile, checkout voucher, edit profile, support, city, search-adjacent forms).

## 10. KazmoChip

**Name:** `KazmoChip` â€” `KazmoChipVariant.filter | selected | soft | accentSoft | disabled`.
**Purpose:** Provide a compact filter/choice control.
**Anatomy:** optional icon â†’ label; optional disabled state.
**Variants:** filter, active, soft, accent-soft, disabled; height 36 except hero 30/32.
**States:** default, active, focus, disabled; hover is pointer-only.
**Sizes:** 36 height / 999 / 12 horizontal / 4 gap / 13/16/600; icon 14.
**Tokens:** surface, border-control, accent, accent-soft, surface-subtle, ink-muted.
**Parameters:** `label`, `selected`, `icon`, `onTap`, `disabled`.
**Do:** use a chip row for filters; keep active fill accent.
**Do not:** use the status pill as a filter control; hide unavailable choices.
**Used by:** 10 primary screens (home, search, lounge, booking, checkout, tournaments, filter sheets, notifications).

## 11. KazmoBottomNavigation

**Name:** `KazmoBottomNavigation` â€” root tabs only.
**Purpose:** Switch between home, bookings and profile.
**Anatomy:** Rounded 64 bar â†’ icon + label per item â†’ active pill.
**Variants:** home, bookings, profile active; no other destinations.
**States:** default, active; no disabled item on the board.
**Sizes:** 64 height / 20 radius / 16 gutters / 8 vertical / 12 horizontal / 22 icon / 11/14 label.
**Tokens:** surface, border, accent, on-accent, ink-2.
**Parameters:** `activeKey`, `items`, `onSelect`.
**Do:** keep labels visible; keep the bar in every root state.
**Do not:** show a back control on a root tab; add a fourth tab.
**Used by:** home, my bookings, profile and their loading/empty/error states (3 primary screens).

## 12. KazmoListRow

**Name:** `KazmoListRow` â€” `KazmoRowVariant.standard | icon | toggle | danger`.
**Purpose:** Render a tappable setting/navigation row with an optional icon, value and chevron.
**Anatomy:** Optional 36 icon â†’ title/subtitle â†’ badge/value â†’ chevron.
**Variants:** standard, icon, toggle, danger; last row without divider.
**States:** default, pressed, focus, disabled/chevron off.
**Sizes:** min 56; padding 12 0; gap 12; icon 36; title 14/20/600; sub 12/18; chevron 16.
**Tokens:** surface, border, surface-subtle, accent-soft, ink, ink-2.
**Parameters:** `label`, `value`, `icon`, `tone`, `trailing`, `chevron`, `onTap`.
**Do:** keep the 12 vertical rhythm; use a toggle trailing where needed.
**Do not:** put a full card inside a row; use it for static body text.
**Used by:** 5 primary screens (profile, edit profile, notification settings, help support, terms).
 
## 13. KazmoDialog

**Name:** `KazmoDialog` â€” `KazmoDialogTone.success | warning | danger`; extra content.
**Purpose:** Present a focused confirmation or outcome.
**Anatomy:** 54 tone icon â†’ 20 title â†’ 12/19 desc â†’ extra â†’ stacked 48 actions.
**Variants:** success, warning, danger; with extra code/QR/money; default Done.
**States:** default, busy/disabled; error handled inside.
**Sizes:** width 320; radius 20; padding 24; icon 54; title 20/28/700; desc 12/19; actions gap 8.
**Tokens:** surface, success/warning/danger soft, shadow-dialog, scrim, button tokens.
**Parameters:** `title`, `description`, `tone`, `icon`, `extra`, `actions`.
**Do:** keep the money/QR/code entirely inside the dialog; keep actions stacked.
**Do not:** use the destructive triangle for a routine confirmation; hide the outcome under a toast.
**Used by:** 8 primary screens (redeem points success, booking cancel, pending confirmations, active staff, completion, tournament actions).

## 14. KazmoSheet

**Name:** `KazmoSheet` â€” standard bottom sheet.
**Purpose:** Hold a secondary task without leaving the screen.
**Anatomy:** Scrim â†’ bottom sheet â†’ grabber â†’ title/close â†’ scroll body â†’ actions.
**Variants:** standard max 90%; transfer payment sheet full-height; filter/voucher/extend/extras sheets.
**States:** default, scrollable body, actions visible; transfer top-anchored drift.
**Sizes:** radius 20 top; padding 8/16/16; max-height 90%; head 20/28/700; actions 12 top.
**Tokens:** surface, border, scrim, shadow-dialog, button tokens.
**Parameters:** `title`, `body`, `actions`, `onClose`, `fullHeight`.
**Do:** keep the primary action visible; use 20 radius.
**Do not:** use a full-height top sheet for a standard task; hide the close.
**Used by:** 6 primary screens (checkout vouchers, transfer, active extend/extras, tournament filters).

## 15. KazmoToast

**Name:** `KazmoToast` â€” `KazmoToastTone.none | success`.
**Purpose:** Short feedback for a save/copy/refresh action.
**Anatomy:** info/check icon â†’ message â†’ optional action.
**Variants:** neutral, success; no stacked toast component on the board.
**States:** default; transient.
**Sizes:** full width 16 gutters; bottom 112; radius 12; padding 12/16; 12/18.
**Tokens:** ink, white, success (#065F46 in the board), shadow-dialog.
**Parameters:** `message`, `tone`, `action`.
**Do:** use for non-critical transient feedback.
**Do not:** use as the only money confirmation; cover a footer action.
**Used by:** 3 primary screens/state surfaces (notification settings, lounge closed, copy/offline-ish feedback).

## 16. KazmoSegmentedControl

**Name:** `KazmoSegmentedControl` â€” pill variant.
**Purpose:** Switch between two to four local views.
**Anatomy:** 4 padding track â†’ 32 segments â†’ active surface.
**Variants:** 32 default; home filter override 36.
**States:** default, active, focus; no disabled state on the board.
**Sizes:** height 32 (+4 track padding); radius 999; 13/16/600; gap 4.
**Tokens:** surface-subtle, surface, accent, ink-2, shadow-card.
**Parameters:** `items`, `selected`, `onSelected`.
**Do:** use for same-screen views; keep active clear.
**Do not:** use for navigation; vary height by screen.
**Used by:** 4 primary screens (my bookings, vouchers, notifications, terms tabs).

## 17. KazmoTabs

**Name:** `KazmoTabs` â€” underline and pill tabs.
**Purpose:** Show tabular subviews with an active indicator.
**Anatomy:** label â†’ optional count â†’ 2 px underline / pill active.
**Variants:** underline, pill, count, overflow.
**States:** default, active, focus; no disabled tab.
**Sizes:** 44 tab height; 2 indicator; 16 gap; label 13/16/600; count 11.
**Tokens:** surface, border, accent, accent-soft, ink-2.
**Parameters:** `items`, `selected`, `onSelected`, `variant`, `counts`.
**Do:** keep active visible; use counts where data-bound.
**Do not:** hide a tab by role; use tabs for routes.
**Used by:** 4 primary screens (my bookings, terms, notifications, tournament detail tabs).

## 18. KazmoAvatar

**Name:** `KazmoAvatar` â€” sizes 32/36/44/58/62.
**Purpose:** Identify a person by initials or image.
**Anatomy:** Circle â†’ initials/photo â†’ optional badge.
**Variants:** initials, soft, purple gradient, photo; 5 sizes.
**States:** image fallback; no interactive state.
**Sizes:** 32/36/44/58/62; radius 999; 12-20 font.
**Tokens:** accent, accent-soft, purple gradient, ink, white.
**Parameters:** `size`, `initials`, `image`, `tone`, `badge`.
**Do:** keep the initials/fallback; use a consistent size by context.
**Do not:** stretch an image; use a real customer photo in fixture.
**Used by:** 5 primary screens (home, profile, edit profile, reviews, notifications).

## 19. KazmoSearchField

**Name:** `KazmoSearchField` â€” shell/standard.
**Purpose:** Enter a query and open search/results.
**Anatomy:** Search icon â†’ placeholder/value â†’ optional filter button.
**Variants:** 44 home/search; 46 tournament search; 44 search screen field.
**States:** default, focus, typed; no disabled on board.
**Sizes:** 44/46 height; 999 or 12 radius; 13/16; 17 icon; 8 gap.
**Tokens:** surface, border, border-control, ink-muted, accent-soft.
**Parameters:** `value`, `onChanged`, `placeholder`, `onFilter`.
**Do:** keep one search affordance per screen; mirror icon side.
**Do not:** use 46 in one place and 44 elsewhere without recording drift.
**Used by:** 3 primary screens (home, search, tournaments).

## 20. KazmoSummaryRow

**Name:** `KazmoSummaryRow` â€” key/value, total, edit.
**Purpose:** Render a labelled money/fact row in a summary card.
**Anatomy:** Key â†’ value/amount â†’ optional edit or divider.
**Variants:** normal, total, discount, edit.
**States:** default, muted, editable.
**Sizes:** min 36; gap 8; key 12/18; value 14/20; total 18/24/700; divider 1.
**Tokens:** ink, ink-2, success, border, price.
**Parameters:** `label`, `value`, `variant`, `onEdit`, `divider`.
**Do:** use for line items; align values on the inline-end.
**Do not:** use a total style for a rate; use a row for a screen title.
**Used by:** 4 primary screens (booking, checkout, confirmed, lounge details).

## 21. KazmoFooterBar

**Name:** `KazmoFooterBar` â€” sticky action footer.
**Purpose:** Keep the primary action and total visible above the safe area.
**Anatomy:** Label/total/price pair â†’ primary action; optional note.
**Variants:** lounge start rate, booking total, checkout total/timer, tournament fee.
**States:** default, busy, disabled/expired.
**Sizes:** 12/16 padding; 48 action; 20 total; 11 label; safe area via scroll clearance.
**Tokens:** surface, border, shadow-bar, accent, ink, ink-2.
**Parameters:** `label`, `amount`, `originalAmount`, `actionLabel`, `onAction`, `disabled`.
**Do:** show both figures; keep total and action in one bar.
**Do not:** hide a timer or fee below the fold; cover it with a toast.
**Used by:** 4 primary screens (lounge details, booking, checkout, tournament details).

## 22. KazmoBrandLockup

**Name:** `KazmoBrandLockup` â€” K mark + AZMO / text KAZMO.
**Purpose:** Render the approved KAZMO brand treatment.
**Anatomy:** 44 K mark â†’ 8 gap â†’ 30 Orbitron AZMO; text-only KAZMO for splash/headers.
**Variants:** lockup, text-only, large mark; light/dark.
**States:** static.
**Sizes:** mark 44; wordmark 30/30; gap 8; baseline aligned; large mark 34.
**Tokens:** ink, accent, white, accent-soft; Orbitron/Tajawal.
**Parameters:** `large`, `textOnly`.
**Do:** keep K left of AZMO in both locales.
**Do not:** redraw the canonical mark; use a different wordmark font.
**Used by:** 5 primary screens (splash, onboarding, sign-in, sign-up, verify OTP).

## 23. KazmoTierCard

**Name:** `KazmoTierCard` â€” compact/full.
**Purpose:** Show loyalty balance, tier, multiplier and next-tier progress.
**Anatomy:** Tier/multiplier â†’ balance â†’ next-tier line â†’ progress.
**Variants:** profile full, redeem compact.
**States:** default; no disabled.
**Sizes:** radius 16; padding 16; points 28/36/700; progress 6; tier pill 24; dark surface.
**Tokens:** live, accent-soft, accent, white, progress.
**Parameters:** `balance`, `tierLabel`, `multiplier`, `nextTier`, `pointsToNext`.
**Do:** keep the tier label one word per locale; show progress.
**Do not:** name the current tier in the progress sentence.
**Used by:** 2 primary screens (profile, redeem points).

## 24. KazmoLoungeCard

**Name:** `KazmoLoungeCard` â€” grid card.
**Purpose:** Show a lounge with image, rating, area, distance, price and discount.
**Anatomy:** 115 image â†’ open pill/heart â†’ name â†’ rating/area/km â†’ price â†’ discount note.
**Variants:** with/without offer; home/search/favorites.
**States:** normal, image fallback; no selected.
**Sizes:** image 115 (3:2 at 173 width); body 16; name 14/20/700; meta 11/14; price 18/24/700.
**Tokens:** card 16, accent, warning, success, ink-muted, money.
**Parameters:** `name`, `image`, `rating`, `area`, `distance`, `price`, `oldPrice`, `offerLabel`.
**Do:** keep both figures when an offer exists; keep image ratio.
**Do not:** show a bare `-20%` badge; stretch the image.
**Used by:** 3 primary screens (home, search, favorites).

## 25. KazmoStatTile

**Name:** `KazmoStatTile` â€” value/currency.
**Purpose:** Show a small metric in a tournament/history summary.
**Anatomy:** value â†’ label; optional accent.
**Variants:** value, currency; two-up grid.
**States:** default, unavailable.
**Sizes:** min 72; padding 12; value 20/28/700; label 11/14; radius 12.
**Tokens:** surface-subtle, ink, accent, radius 12.
**Parameters:** `value`, `label`, `accent`.
**Do:** use for one number; keep label short.
**Do not:** use for a sentence; show a currency without the currency label.
**Used by:** 2 primary screens (tournament details, tournament history).

## Local single-screen components (not generalised)

These are in the board and are needed by one screen each. They should stay local unless a later screen repeats them:

- `KazmoOTPInput` â€” verify OTP (6 cells 48Ã—56).
- `KazmoQRCode` â€” booking confirmed (QR + booking code).
- `KazmoDateStrip` â€” lounge details (date chips).
- `KazmoTicketCard` â€” my vouchers (perforated ticket).
- `KazmoLiveBanner` â€” home (live session strip).
- `KazmoStepDots` â€” onboarding (3 dots).
- `KazmoRoomCard` â€” lounge details (3 instances on one screen).
- `KazmoUploadBox` â€” transfer proof (camera/gallery/receipt).
- `KazmoPaymentMethodCard` â€” checkout (radio payment cards).
- `KazmoProgressRing` â€” active session (timer ring).
- `KazmoDocumentMeta` â€” terms (version/published/language).
- `KazmoTournamentCard` â€” tournaments (hero card).
- `KazmoRewardOption` â€” redeem points (reward option card).

Recorded here rather than expanded into a general component because the board shows one screen only for each.

