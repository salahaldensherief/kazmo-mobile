# Dashboard components

**Count:** 27 components (7 carry-every-screen components + 20 part-two components).
**Coverage:** 36 routed surfaces are mapped in `dashboard-board/board/coverage.md`.
The component set is complete for those surfaces; screen artboards are not built yet.
Ten additional components are listed as screen-pass gaps in coverage.

The component spec below is copied whole from `dashboard-board/board/components.md`.
It is the source of truth for names, variants, states, sizes, tokens, parameters and
usage. Do not edit it in the handoff copy.

---

# KAZMO dashboard — component specifications

Built in the seven-component first tranche. One artboard set per component:
`board/components/<component>/<lang>-<theme>.png` at 1440 × 1024.
Fixtures are synthetic: `FIX-BK-*`, `FIX-SH-*`, `FIX-REF-*`, `ops@example.test`.

Global rules for every component:

- Fonts: Tajawal for UI, Orbitron only for the KAZMO wordmark.
- Numerals are Western digits in both locales. Arabic currency label is `ج.م`;
  English is `EGP`.
- Numbers are wrapped in an LTR isolate inside RTL text.
- No component formats, rounds or recalculates money.
- No component decides business permission or transition legality. It renders a
  supplied state and calls a supplied callback.
- Every interactive component has a visible focus ring. No focus is implemented
  through colour alone.

## 1. KazmoMoneyDisplay

**Name:** `KazmoMoneyDisplay` — `KazmoMoneyVariant.amount | negative | discountPair | unknown`

**Purpose:** Display a money figure supplied by the server without formatting or
recalculating it.

**Anatomy:** Label (optional) → value row → original amount (discount pair only) →
currency label → optional note (unknown).

**Variants:**
- `amount` — one current value.
- `negative` — a negative amount, rendered in danger ink.
- `discountPair` — struck original beside the current amount, both figures visible.
- `unknown` — em dash with an explanation; no number is invented.

**States:** `default`, `muted` (value unavailable for display, not editable),
`unknown`. Non-interactive; no hover/focus/active state.

**Sizes:**
- Large/display value: 28/36/700; currency 13/16/600; label 12/18/400.
- Compact/table value: 18/24/700; original value 14/20/600.
- Gap between original and current: 8; gap to currency: 8.
- No fixed height; artboard cards are 150 minimum.

**Tokens:** `ink`, `ink-2`, `ink-muted`, `danger`, type display/price/caption,
`font-variant-numeric: tabular-nums`, radius 16 on the containing card only.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `amount` | `String` | — | yes, unless `unknown` |
| `currency` | `String` | locale currency label | no |
| `variant` | `KazmoMoneyVariant` | `amount` | no |
| `originalAmount` | `String?` | null | required when `discountPair` |
| `muted` | `bool` | false | no |
| `unknownNote` | `String?` | null | required when `unknown` |
| `semanticsLabel` | `String?` | auto | no |

**Do:** pass the exact server value; keep both figures for a discount; use an em
dash and explanation when the value is unavailable.

**Do not:** derive total from base and discount; format thousands differently from
the app; show a zero when the value is unknown.

**Used by:** Live Operations rows, booking details, payment verification dialog,
order/receipt panels, shift summary, payouts, reports, loyalty balances.

## 2. KazmoStatusChip

**Name:** `KazmoStatusChip` — `KazmoStatusKind.booking | payment | payout`

**Purpose:** Render the exact status vocabulary without collapsing booking,
payment or payout state.

**Anatomy:** Optional 6 px dot → label. No icon by default; a chip may optionally
carry a supplied leading icon.

**Variants / values:**
- Booking: `pending`, `pending_verification`, `upcoming`, `in_progress`,
  `completed`, `cancelled`, `rejected`.
- Payment: `unpaid`, `partial`, `paid`, `refunded`.
- Payout: `pending`, `approved`, `processing`, `paid`, `failed`, `cancelled`,
  `reversed`, `needs_review`.
- Tone is a semantic mapping from the status; the component does not infer a
  different status from the tone.

**States:** `default`, `hover`, `focus`, `active`, `disabled` when the chip is
interactive (filter/removal). Non-interactive chips render `default` only.
`loading` is not a status; a skeleton lives in the surrounding table.

**Sizes:** height 28; radius 999; padding 10 horizontal; gap 6; dot 6 × 6; label
12/16/600. Icon 14.

**Tokens:** `accent-soft/accent`, `success-soft/success`, `warning-soft/warning`,
`danger-soft/danger`, `surface-2/ink-2`, `ink/surface` for live. Focus ring.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `kind` | `KazmoStatusKind` | — | yes |
| `status` | `String` | — | yes |
| `label` | `String` | localized status | no |
| `showDot` | `bool` | true | no |
| `onTap` | `VoidCallback?` | null | no |
| `disabled` | `bool` | false | no |
| `tooltip` | `String?` | null | no |

**Do:** use the exact source status; show booking and payment side by side; keep
`pending_verification` distinct from `paid`.

**Do not:** use one chip for both booking and payment; invent a status such as
“active” outside the enum; hide a terminal state.

**Used by:** Live Operations table/cards, booking details, payment verification,
payout tables, shift list, audit activity rows, reports.

## 3. KazmoButton

**Name:** `KazmoButton` — `KazmoButtonVariant.primary | secondary | ghost | destructive | iconOnly`

**Purpose:** Trigger one supplied action with a predictable keyboard and pointer
target.

**Anatomy:** Optional leading icon → label → optional trailing icon. Loading
replaces the leading icon with a 16 px spinner and disables repeated activation.
Icon-only has a single centred icon plus an accessible label.

**Variants:** primary, secondary, ghost, destructive, icon-only.
**States:** default, hover, focus, active, disabled, loading. Focus ring is 2 px
surface gap + 2 px accent ring. Loading is not an enabled state; the action is
blocked while busy.

**Sizes:** height 48; radius 12; padding 16 horizontal; gap 8; icon 16; icon-only
48 × 48; label 14/20/700.

**Tokens:** `accent`, `accent-press`, `on-accent`, `surface`, `border-control`,
`surface-2`, `danger`, `ink-muted`, focus ring.
**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `label` | `String?` | null | yes unless iconOnly |
| `onPressed` | `VoidCallback?` | null | no; null renders disabled |
| `variant` | `KazmoButtonVariant` | primary | no |
| `icon` | `Widget?` | null | no |
| `trailingIcon` | `Widget?` | null | no |
| `busy` | `bool` | false | no |
| `disabled` | `bool` | false | no |
| `block` | `bool` | false | no |
| `semanticLabel` | `String?` | null | required for iconOnly |

**Do:** keep destructive action labels explicit; show loading on the button that
owns the request; keep 48/12 in all variants.

**Do not:** use colour alone for destructive meaning; fake a disabled permission;
put money-changing logic inside the button.

**Used by:** Every screen in the inventory. Primary tranche examples: live
operations, payment verification, shift close, dialogs, filters.

## 4. KazmoTextField

**Name:** `KazmoTextField` — `KazmoTextFieldVariant.plain | prefixSuffix | multiline`

**Purpose:** Capture or display a single field value with helper/error context.

**Anatomy:** Label + required marker → input container → optional prefix → value /
placeholder → optional suffix → helper or error line.

**Variants:** plain; prefix/suffix (search, currency, reference); multiline.
**States:** default, focus, filled, error, disabled. Focus ring visible. Error
uses danger border, danger soft background and an error line. Disabled is
read-only, not a permission decision by itself.

**Sizes:** height 56; radius 12; padding 14 horizontal; gap 8; label 13/16/600;
input 14/20/400; helper/error 12/18/400; multiline minimum 104; icon 18.

**Tokens:** `surface`, `surface-2`, `border-control`, `accent`, `danger`,
`danger-soft`, `ink`, `ink-muted`, focus ring.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `label` | `String` | — | yes |
| `value` | `String` | '' | no |
| `onChanged` | `ValueChanged<String>?` | null | no |
| `hint` | `String?` | null | no |
| `error` | `String?` | null | no |
| `helper` | `String?` | null | no |
| `prefix` | `Widget?` | null | no |
| `suffix` | `Widget?` | null | no |
| `required` | `bool` | false | no |
| `disabled` | `bool` | false | no |
| `maxLines` | `int` | 1 | no; >1 renders multiline |

**Do:** keep label outside the input; reserve helper line height to prevent
jumping; show prefix/suffix only when they add meaning.

**Do not:** put error and helper in the same line; use placeholder as the only
label; use a text field for a value that should be a select.

**Used by:** Login, onboarding, room/extras/pricing forms, add booking, staff,
marketing, support, filters.

## 5. KazmoDataTable<T>

**Name:** `KazmoDataTable<T>` — `KazmoTableDensity.standard | dense`

**Purpose:** Render a scannable, sortable operations table supplied with rows and
state.

**Anatomy:** Toolbar (search, filters, result count) → bulk action bar when
selected → header row → body rows → footer (range, pagination). Row actions are
`more` + a supplied overflow action. State overlays replace body: loading
skeleton, empty, error.

**Variants:** standard (56 row), dense (44 row).
**States:** loading, populated, empty, error; sorted column; selected row; hover
row; focused row; disabled row action; footer with/without pagination.
**Sizes:** toolbar 64; bulk bar 48; header 44; standard row 56; dense row 44;
footer 52; cell padding 12; dense padding 10; icon 16/18; header 11/14/700; cell
12/16/400; dense 11/14/400; radius 16 on the surrounding card.

**Tokens:** `surface`, `surface-2`, `border`, `border-control`, `accent`,
`accent-soft`, `danger`, `ink`, `ink-2`, `ink-muted`, skeleton, focus ring.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `columns` | `List<KazmoTableColumn<T>>` | — | yes |
| `rows` | `List<T>` | [] | yes |
| `state` | `KazmoTableState` | populated | no |
| `density` | `KazmoTableDensity` | standard | no |
| `selectedIds` | `Set<String>` | {} | no |
| `sort` | `KazmoTableSort?` | null | no |
| `onSort` | `ValueChanged<KazmoTableSort>?` | null | no |
| `onRowTap` | `ValueChanged<T>?` | null | no |
| `rowActions` | `Widget Function(T)?` | null | no |
| `emptyState` | `Widget?` | default | no |
| `errorState` | `Widget?` | default | no |
| `onRetry` | `VoidCallback?` | null | no |
| `page` | `int` | 1 | no |
| `pageCount` | `int` | 1 | no |
| `onPage` | `ValueChanged<int>?` | null | no |

**Do:** keep header sticky in a scrolling table; make the whole row a focus target;
show the selected row with accent-soft, not a filled primary surface.

**Do not:** hide row actions; mutate row data on selection; use the table for a
single record where a detail panel is clearer.

**Used by:** Live Operations, bookings history, shift history, rooms, extras,
staff, payouts, audit, loyalty, users, lounges, KYC, tickets, tournaments.

## 6. KazmoDialog

**Name:** `KazmoDialog` — `KazmoDialogVariant.standard | destructive | moneyConfirmation`

**Purpose:** Present a focused decision with explicit actions and, for money, every
number needed to decide.

**Anatomy:** Header (eyebrow optional, title, close) → body (icon optional, text,
fields, money summary, warning note) → action row. Scrim behind.

**Variants:**
- standard — information/form decision.
- destructive — irreversible action; danger icon and danger note.
- moneyConfirmation — gross, discount, total, deposit and balance/due; amount rows
  use `KazmoMoneyDisplay`; confirmation names the action, not just “OK”.

**States:** default, submitting, disabled actions while submitting, error message
inside body. Focus ring on actions; focus trap is an implementation requirement.

**Sizes:** standard/destructive 390 wide; money 470; max-height 700; radius 20;
padding 20; title 20/28/700; body 14/20/400; actions 48; gap 8; scrim
`rgba(17,24,39,.46)` light / `rgba(0,0,0,.62)` dark.

**Tokens:** `surface`, `border`, `border-control`, `danger`, `danger-soft`,
`warning`, `warning-soft`, `accent`, `scrim`, `shadow-dialog`, buttons 48/12.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `variant` | `KazmoDialogVariant` | standard | no |
| `title` | `String` | — | yes |
| `eyebrow` | `String?` | null | no |
| `body` | `Widget` | — | yes |
| `actions` | `List<Widget>` | — | yes |
| `onClose` | `VoidCallback?` | null | no |
| `dismissible` | `bool` | true | no |
| `busy` | `bool` | false | no |
| `error` | `String?` | null | no |
| `icon` | `Widget?` | null | no |

**Do:** make money confirmation show both figures and the due/remaining amount;
keep close available unless the action is a required gate.

**Do not:** use a generic “confirm” for destructive or money actions; hide the
scrim; use the load-failure triangle for a routine confirmation.

**Used by:** payment verification, refund, extend, swap, discount, shift close,
open shift, payouts, staff permissions, tournament disputes, destructive filters.

## 7. KazmoSideNavigation

**Name:** `KazmoSideNavigation` + `KazmoSideNavItem` — `KazmoNavLayout.expanded | collapsed`

**Purpose:** Present the desktop route map with permission-aware items and no fake
affordances.

**Anatomy:** Brand block (KAZMO wordmark + role) → groups → items → footer
(language, sign out). Item: icon, label, optional count, optional lock + reason.
Expanded 260; collapsed 80.

**Variants:** expanded, collapsed.
**States per item:** default, hover, focus, active, disabled/permission-locked.
Locked is a disabled item with a visible reason; it is not hidden and not a fake
enabled item. Count is data-bound; if unknown, no count is rendered.

**Sizes:** expanded 260; collapsed 80; item 44; item radius 10; item padding 10;
gap 10; group label 10/14/700; label 13/18/600; count 22 high; icon 18; footer
item 44; group separator 1.

**Tokens:** `surface`, `border`, `accent-soft`, `accent`, `ink`, `ink-2`,
`ink-muted`, `surface-2`, focus ring.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `layout` | `KazmoNavLayout` | expanded | no |
| `activeKey` | `String` | — | yes |
| `groups` | `List<KazmoNavGroup>` | — | yes |
| `items` | `List<KazmoNavItem>` | — | yes |
| `onSelect` | `ValueChanged<String>` | — | yes |
| `userRoleLabel` | `String` | — | yes |
| `footerItems` | `List<KazmoNavItem>` | language/signout | no |
| `permissionResolver` | `bool Function(KazmoNavItem)` | null | no |

`KazmoNavItem`: `key`, `label`, `icon`, `count`, `lockedReason`, `enabled`.
`KazmoNavGroup`: `label`, `items`.

**Do:** keep the active item visible; show a permission lock and reason; keep the
brand wordmark KAZMO.

**Do not:** hide a permission-locked item silently; fake a count; put a back
control in a root screen’s navigation.

**Used by:** Dashboard shell on every authenticated route; platform and lounge
variants compose different groups from the same component.

## Reused and adapted from the mobile set

| Component | Disposition |
|---|---|
| Button | Reused shape, type, 48 height, 12 radius; added desktop focus ring and icon-only variant. |
| Text field | Reused 56 height / 12 radius / label and helper pattern; added prefix/suffix and multiline states. |
| Status chip | Reused pill and semantic colours; adapted height to 28 for desktop table density. |
| Money display | Adapted mobile price pattern to a dedicated display with negative, pair and unknown variants. |
| Dialog | Reused 20 radius and scrim; added desktop max widths, money confirmation and destructive confirmation. |
| Data table | New desktop component; no mobile equivalent. |
| Side navigation | New desktop component; no mobile equivalent. |

## 8. KazmoTopBar

**Name:** `KazmoTopBar` — page header; no enum.

**Purpose:** Show the current page identity, optional breadcrumb, and page-level actions without carrying business logic.

**Anatomy:** Leading slot (optional back/menu) → title block (breadcrumb, title) → flexible spacer → page action group.

**Variants:** title only; breadcrumb + title; title + page action group; status + actions.
**States:** default; busy/disabled actions supplied by page; no internal action state.

**Sizes:** bar height 64; horizontal padding 20; title 20/28/700; breadcrumb 11/14/400; gap 16; page action height 48/12; icon action 48/12; status pill 28.

**Tokens:** `surface`, `border`, `ink`, `ink-2`, `ink-muted`, `accent-soft/accent`, button tokens, focus ring.

**Parameters:**
| Name | Type | Default | Required |
|---|---|---|---|
| `title` | `String` | — | yes |
| `breadcrumbs` | `List<Widget>?` | null | no |
| `leading` | `Widget?` | null | no |
| `actions` | `List<Widget>?` | null | no |
| `status` | `Widget?` | null | no |

**Do:** keep page actions in one group; make the first action the primary page action; let root pages omit `leading`.

**Do not:** put row-scoped actions in the top bar; invent a back control on a root screen.

**Used by:** every routed screen; TopBar is the shell/page header, not the board chrome.

## 9. KazmoEmptyState

**Name:** `KazmoEmptyState` — `KazmoEmptyVariant.withAction | noAction | permissionLocked`.

**Purpose:** Explain that a loaded collection is empty and offer only the action the role can perform.

**Anatomy:** Icon/illustration slot → title → one-line body → single action or no action.

**Variants:** withAction, noAction, permissionLocked.
**States:** default; permissionLocked is disabled with a reason; no interactive states unless action exists.

**Sizes:** card padding 32/24; glyph 48; title 16/22/700; body 13/18/400; gap 8; action 48/12; max body 320.

**Tokens:** `surface`, `border`, `accent-soft`, `ink`, `ink-2`, `ink-muted`, button tokens.

**Parameters:** `icon`, `title`, `body`, `actionLabel`, `onAction`, `permissionReason`.
**Do:** use the same empty structure across tables; keep one action.
**Do not:** offer “Create” to a role without permission; use an error glyph for empty.
**Used by:** Live Operations, bookings, rooms, extras, staff, reviews, marketing, tournaments, payouts, loyalty, tickets, audit, search, KYC.

## 10. KazmoErrorState

**Name:** `KazmoErrorState` — `KazmoErrorVariant.load | action`.

**Purpose:** State what could not be loaded, optionally why, and offer retry.

**Anatomy:** Error glyph → title `مش قادرين نجيب X` → body/reason → retry action.
**Variants:** load failure; action failure with back + retry.
**States:** default; retry busy; retry disabled/error.
**Sizes:** card padding 32/24; glyph 48; title 16/22/700; body 13/18/400; action 48/12; gap 8.

**Tokens:** `danger-soft/danger`, `ink`, `ink-2`, button tokens, focus ring.
**Parameters:** `title`, `body`, `reason`, `onRetry`, `onBack`.
**Do:** use the colloquial `مش قادرين` pattern; keep retry actionable.
**Do not:** use the load-failure triangle for a routine confirmation; say “no data” when the request failed.
**Used by:** all data routes, dashboard, drawers, dialogs.

## 11. KazmoSkeleton

**Name:** `KazmoSkeleton` — `KazmoSkeletonVariant.table | card | statTile`.

**Purpose:** Occupy the boxes of the eventual content during loading.

**Anatomy:** table: header/rows; card: media/lines; stat: label/value/delta.
**Variants:** table, card, statTile.
**States:** static; optional shimmer that stops under reduced motion.

**Sizes:** table row mirrors 56; dense 44; card/stat minimum 126; radius 16; skeleton bars radius 6/8; 4px grid.
**Tokens:** `--skeleton`, surface/border radius, `prefers-reduced-motion`.
**Parameters:** `variant`, `rows`, `animate`, `dense`.
**Do:** match final dimensions; keep the header in place.
**Do not:** use a spinner where a known box exists; animate under reduced motion.
**Used by:** every loading route; table, card and overview states.

## 12. KazmoToast

**Name:** `KazmoToast` — `KazmoToastTone.success | warning | error`.

**Purpose:** Short-lived feedback that never carries the only statement of a money outcome.

**Anatomy:** Tone glyph → message → optional action → optional close.
**Variants:** success, warning, error; with/without action; dismissible.
**States:** default, hover, focus, dismissed; action busy.
**Sizes:** min 56; radius 12; padding 12/14; glyph 28; gap 10; max width 520; bottom inline-end 24; gap 8; max 3 stacked.

**Tokens:** surface, border, success/warning/danger soft, ink, accent, focus ring.
**Parameters:** `tone`, `message`, `actionLabel`, `onAction`, `onDismiss`, `duration`.
**Do:** state money outcome on the surface as well; let action be optional.
**Do not:** use a toast as the only payment confirmation; cover a primary action; stack more than three.
**Used by:** all mutations; ticket/reply success, save, copy, refresh.

## 13. KazmoAlert

**Name:** `KazmoAlert` — `KazmoAlertTone.info | warning | error | success`.

**Purpose:** Persistent or dismissible inline context attached to the surface.

**Anatomy:** Tone glyph → title/body → optional close → optional action.
**Variants:** info, warning, error, success; dismissible and persistent.
**States:** default, dismissed; action busy/disabled.
**Sizes:** radius 12; padding 12/14; gap 10; title 13/18/700; body 12/18/400; close 20.
**Tokens:** tone soft/border, ink, accent, focus ring.
**Parameters:** `tone`, `title`, `body`, `dismissible`, `onDismiss`, `action`.
**Do:** keep persistent alerts non-blocking; use for policy/permission context.
**Do not:** use a toast in place of a persistent money status; hide the close for mandatory alerts unless specified.
**Used by:** live operations, shift, payouts, KYC, settings, system, profile.

## 14. KazmoSelect

**Name:** `KazmoSelect` — `KazmoSelectVariant.single | multi | searchable`.

**Purpose:** Choose one or more options from a controlled list.

**Anatomy:** Label → control (value/tag, chevron, search when searchable) → menu → option (check/hover/disabled).
**Variants:** single, multi, searchable; empty, disabled.
**States:** closed, open, hover, focus, disabled, empty, selected.
**Sizes:** control 56, radius 12; option 44, radius 8; menu padding 6; tag 24; menu radius 12.
**Tokens:** surface, border-control, accent, accent-soft, ink, ink-2, focus ring.
**Parameters:** `value`, `options`, `open`, `onOpen`, `onSelect`, `searchable`, `multi`, `disabled`, `emptyLabel`.
**Do:** keep selected tags readable; render no-results inside the menu.
**Do not:** hide unavailable options; invent an option not in the list.
**Used by:** Live Operations, rooms, extras, pricing, staff, marketing, tournaments, loyalty, support, users, settings.

## 15. KazmoDateField

**Name:** `KazmoDateField` — `KazmoDateFieldVariant.single | range`.

**Purpose:** Choose a date or a date range with a calendar.

**Anatomy:** Label → control → calendar (month header, weekday row, days) → helper/error.
**Variants:** single, range; closed, open, disabled, error.
**States:** closed, open, focus, selected, in-range, disabled, error.
**Sizes:** control 56/12; calendar radius 12; day cell 30; header 12/18/700; weekday 9; gap 2; 4px grid.
**Tokens:** surface, border-control, accent, accent-soft, ink-muted, danger, focus ring.
**Parameters:** `value`, `rangeEnd`, `open`, `onOpen`, `onSelect`, `disabled`, `error`, `locale`.
**Do:** mirror weekday order for RTL; keep numerals LTR.
**Do not:** silently accept a disabled date; show a date format different from the app.
**Used by:** Live Operations filters, reports, payouts, marketing, tournaments, audit, bookings.

## 16. KazmoTimeField

**Name:** `KazmoTimeField` — `KazmoTimeFieldVariant.h12 | h24`.

**Purpose:** Choose a time with a scrollable hour/minute/period picker.

**Anatomy:** Label → control → picker columns (hour, minute, period) → helper/error.
**Variants:** 12-hour, 24-hour; closed, open, disabled, error.
**States:** closed, open, hover, focus, selected, disabled, error.
**Sizes:** control 56/12; option 34; picker padding 8; row 34; radius 12.
**Tokens:** surface, border-control, accent, accent-soft, ink-muted, danger, focus ring.
**Parameters:** `value`, `format`, `open`, `onOpen`, `onSelect`, `disabled`, `error`.
**Do:** include the period in 12-hour mode; keep numerals LTR.
**Do not:** mix 12/24 formats in the same surface; invent a time zone label.
**Used by:** Live Operations, filters, shift, bookings, opening hours.

## 17. KazmoToggle

**Name:** `KazmoToggle` — `KazmoToggleKind.checkbox | radio | switch`.

**Purpose:** Render a binary or choice control with label, helper and state.

**Anatomy:** Control → label → optional helper; checkbox supports indeterminate.
**Variants:** checkbox, radio, switch.
**States:** default, hover, focus, checked/selected, indeterminate, disabled.
**Sizes:** control 20; switch 38×22; gap 10; label 13/18/600; helper 11/16/400; touch target 44.
**Tokens:** border-control, accent, surface, ink, ink-muted, focus ring.
**Parameters:** `kind`, `checked`, `indeterminate`, `disabled`, `label`, `helper`, `onChanged`.
**Do:** keep the label clickable; show focus ring on the control.
**Do not:** use a switch for a destructive confirmation; hide a disabled choice without reason.
**Used by:** settings, staff permissions, marketing, rooms, extras, pricing, system, support.

## 18. KazmoSegmentedControl / KazmoTabs

**Name:** `KazmoSegmentedControl` + `KazmoTabs` — `KazmoSegmentedVariant.pill`; `KazmoTabsVariant.underline`.

**Purpose:** Switch a local view within the same screen.

**Anatomy:** pill: track + segments + count; underline: tabs + count + active indicator.
**Variants:** pill, underline; with count; horizontal overflow.
**States:** default, hover, focus, active, disabled; count; overflow scroll.
**Sizes:** pill height 32; tabs height 44; indicator 2; count 18/20; gap 4/20; radius 999/0.
**Tokens:** surface-2, accent, accent-soft, ink, ink-2, border, focus ring.
**Parameters:** `items`, `selected`, `onSelected`, `variant`, `counts`.
**Do:** preserve the active position in overflow; keep counts data-bound.
**Do not:** hide a tab because of role; use tabs for navigation between routes.
**Used by:** Live Operations, bookings, reports, payouts, loyalty, settings, support, tournaments.

## 19. KazmoSearchField

**Name:** `KazmoSearchField` — `KazmoSearchState.idle | typing | results | noResults`.

**Purpose:** Search a known collection with clear and optional filter affordance.

**Anatomy:** Search icon → input → clear → results/no-results panel; optional filter button.
**Variants:** idle, typing, results, no results; with filter.
**States:** idle, focus, typing, hover, disabled; clear visible only with value.
**Sizes:** height 44; radius 999; padding 12; icon 16; result row 48; panel radius 12.
**Tokens:** surface, border-control, accent, ink-muted, focus ring.
**Parameters:** `value`, `state`, `results`, `onChanged`, `onClear`, `onFilter`.
**Do:** use ⌘K shortcut only where the shell implements it; keep no-results inside the field panel.
**Do not:** navigate away on every keystroke; show results from a different list.
**Used by:** Live Operations, bookings, rooms, staff, payouts, users, lounges, loyalty, tickets.

## 20. KazmoDrawer

**Name:** `KazmoDrawer` — no variant; widths `480` and `640`.

**Purpose:** Hold details and a decision without leaving the table context.

**Anatomy:** Scrim → panel header (title, close) → scroll body → footer actions.
**Variants:** standard 480; wide 640.
**States:** open, closing, busy footer, scroll-top/bottom.
**Sizes:** width 480/640; max height viewport minus 24; header 64; footer 72; padding 16; radius 20; scrim.
**Tokens:** surface, border, scrim, shadow-dialog, button tokens, focus ring.
**Parameters:** `width`, `title`, `body`, `footer`, `onClose`, `busy`.
**Do:** keep the close and primary action visible; lock body scroll behind the scrim.
**Do not:** hide the money state below the fold; use a drawer for a required shift gate.
**Used by:** Live Operations, booking details, shift details, payout details, KYC, audit, tournament details.

## 21. KazmoStatTile

**Name:** `KazmoStatTile` — `KazmoStatVariant.value | currency | loading`.

**Purpose:** Show one overview metric with optional delta.

**Anatomy:** Label → value → delta direction/period; currency uses money display.
**Variants:** value, currency, loading; delta up/down/none.
**States:** default, loading, unavailable/muted.
**Sizes:** min 126; padding 18; label 11/14/600; value 28/36/700; delta 11/16/600; radius 16.
**Tokens:** surface, border, ink, ink-2, success, danger, money tokens.
**Parameters:** `label`, `value`, `delta`, `deltaDirection`, `period`, `loading`, `currency`.
**Do:** show the comparison period; use money display for currency.
**Do not:** recalculate a delta; show a delta when no baseline exists.
**Used by:** dashboard, reports, payouts, loyalty, shift summary.

## 22. KazmoActivityRow

**Name:** `KazmoActivityRow` — `KazmoActivityVariant.collapsed | expanded`.

**Purpose:** Show an auditable action in a feed.

**Anatomy:** Icon → actor + action → timestamp/reference → expandable detail/status.
**Variants:** collapsed, expanded.
**States:** default, hover, focus, expanded; permission-locked detail not shown.
**Sizes:** row padding 14/16; glyph 36; action 13/18; meta 11/16; detail 11/16; gap 12; separator 1.
**Tokens:** surface-2, border, ink, ink-2, accent, success/danger.
**Parameters:** `icon`, `actor`, `action`, `timestamp`, `reference`, `detail`, `expanded`, `onToggle`.
**Do:** show the reference and timestamp; expand inline rather than opening a modal.
**Do not:** hide the actor; invent a reason for the action.
**Used by:** dashboard, live operations, audit, shift details, payout details, tournament audit.

## 23. KazmoBadge / KazmoCountPill

**Name:** `KazmoBadge` — `KazmoBadgeVariant.count | dot | overflow`; `KazmoCountPill` is the count form.

**Purpose:** Show a small data-bound count or presence marker.

**Anatomy:** dot or count; optional max-width label.
**Variants:** count, dot, overflow, on-avatar.
**States:** default; no count when value is unknown; disabled not applicable.
**Sizes:** height 20; min width 20; radius 999; font 10/700; dot 8; gap 6; max-width 120.
**Tokens:** danger, accent, surface-2, ink-2, on-accent.
**Parameters:** `count`, `max`, `dot`, `label`, `tone`.
**Do:** hide the count if it is not loaded; use `99+` for overflow when `max` is supplied.
**Do not:** hardcode a count; use a badge for a status that belongs in a status chip.
**Used by:** navigation, top bar, tables, notifications, filters.

## 24. KazmoTooltip

**Name:** `KazmoTooltip` — placement `top | right | bottom | left`.

**Purpose:** Provide short contextual help on hover or keyboard focus.

**Anatomy:** Trigger → tooltip bubble → optional shortcut.
**Variants:** four placements; with/without shortcut.
**States:** hidden, hover, focus; no tooltip for disabled controls without reason.
**Sizes:** max width 240; padding 8/10; radius 8; font 11/16; shortcut 9; gap 4.
**Tokens:** ink/surface inverse, border, focus ring.
**Parameters:** `message`, `placement`, `shortcut`, `child`, `show`.
**Do:** open on focus as well as hover; mirror placement in RTL.
**Do not:** put essential money information only in a tooltip; use for long copy.
**Used by:** icon-only buttons, nav locked reason, toolbar shortcuts, table actions.

## 25. KazmoAvatar

**Name:** `KazmoAvatar` — sizes `s28 | s32 | s40 | s48`; group stack.

**Purpose:** Identify a person by image or initials with a fallback.

**Anatomy:** Image/initials/fallback icon → optional count badge.
**Variants:** initials, image, fallback, group stack.
**States:** default, image-failed fallback; no interactive state.
**Sizes:** 28/32/40/48; radius 999; group overlap -8; border 2 surface.
**Tokens:** accent-soft/accent, surface-2/ink-2, surface.
**Parameters:** `size`, `imageUrl`, `initials`, `fallbackIcon`, `badge`.
**Do:** always provide initials/fallback; keep group overlap readable.
**Do not:** use a real customer image in fixtures; stretch an image.
**Used by:** top bar, staff, reviews, activity, drawer, profile, users.

## 26. KazmoToolbar

**Name:** `KazmoToolbar` — `KazmoToolbarVariant.standard | bulk | filterGroup`.

**Purpose:** Provide table-level search, filters and actions; identical to the table toolbar.

**Anatomy:** Search slot → filter group → spacer → result count/action; bulk bar when selected.
**Variants:** standard, bulk, filter group.
**States:** default, focus, filter-open, bulk-selected, disabled.
**Sizes:** height 64; padding 12; search 260×40; filter 40; gap 8; bulk 48; actions 40.
**Tokens:** surface, border, border-control, accent-soft, focus ring.
**Parameters:** `search`, `filters`, `actions`, `selectedCount`, `bulkActions`.
**Do:** use the same dimensions as the data table; keep the bulk bar visible only with selection.
**Do not:** hide active filters; put page-level actions here.
**Used by:** all table screens; Live Operations, bookings, rooms, extras, staff, payouts, users, lounges, audit.

## 27. KazmoPagination

**Name:** `KazmoPagination` — no enum.

**Purpose:** Move through a paged list and change page size.

**Anatomy:** Range/total → page-size select → previous → page numbers → next.
**Variants:** compact and with page-size control.
**States:** first/last disabled; current page active; page-size open; focus.
**Sizes:** height 52; page 32; radius 8; gap 4; font 12; padding 12.
**Tokens:** surface, border, accent, ink-2, focus ring.
**Parameters:** `page`, `pageCount`, `pageSize`, `total`, `onPage`, `onPageSize`.
**Do:** state the total range; keep previous/next disabled at boundaries.
**Do not:** make the current page a button; hide total.
**Used by:** every paged table; Live Operations, bookings, payouts, audit, users, lounges, tickets.
