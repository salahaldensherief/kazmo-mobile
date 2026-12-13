# Drift and decisions

## A. Ten mobile drift cases

Canonical = the version that appears most often on the 36 primary mobile screens.

1. **Button heights.** Inline 32/38/42/44/46/52 px actions exist alongside the canonical 48 px; the 40 px `btn-sm` is an existing compact variant. **Canonical: 48 (or 40 compact).** One-off heights are drift.
2. **Voucher text field.** Checkout uses a 42 px input while every other field is 56. **Canonical: 56.**
3. **Transfer sheet.** It is top-anchored, full-height and `max-height:none`; the house sheet is bottom-anchored at 90%. **Canonical: standard bottom sheet.**
4. **Money size.** 18/24 is the repeated money size; the sticky footer uses 20/24. **Canonical: 18;** the 20 footer total is drift.
5. **Loading.** Most loading screens use a content skeleton; detail/terms surfaces use a centred loading state and profile has a bespoke skeleton. **Canonical: shaped skeleton** where the content shape is known.
6. **Search height.** Home and Search use 44; Tournaments uses 46; the base rule is 48. **Canonical: 44.**
7. **Segmented control.** The base segment is 32; Home overrides it to 36. **Canonical: 32.**
8. **Card/list padding.** Cards are 16; rows are 12 vertical; a tight card uses 12. **Canonical: 16 card / 12 row**; the 12 card is a variant, not a second card style.
9. **Toast success colour.** The success toast uses literal `#065F46` instead of the success token. **Canonical: `--success`.**
10. **Status-pill inline restatement.** The notifications “NEW” badge restates 11/8/4 rules but keeps the same box. **Canonical: base `.pill`;** no visual difference is claimed.

## B. Fifteen mobile-versus-dashboard differences

The platforms share one design language. Differences below are either a rule for the
platform or a value that needs explicit mapping; none is silently normalised.

1. **Status chip.** Mobile 24; dashboard 28. **Canonical per platform:** 24 mobile, 28 desktop. The desktop table needs the taller chip.
2. **Money display.** Mobile line 18, footer 20; dashboard display 28/table 18. **Canonical per context:** mobile 18 line; desktop 28 display and 18 table.
3. **App bar / top bar.** Mobile 56 centred title/back; dashboard 64 breadcrumb/title/page actions. **Rule: per-platform page shell.**
4. **Dialog.** Mobile 320/centred/stacked actions; dashboard 390 standard, 470 money, inline actions. **Canonical per platform:** 320 mobile; 390/470 desktop.
5. **Sheet / drawer.** Mobile bottom sheet 90%; dashboard side drawer 480/640. **Rule: per-platform secondary task.**
6. **Navigation.** Mobile 64 bottom bar; dashboard 260/80 side navigation. **Rule: per-platform navigation.**
7. **Empty / error.** Mobile 64 icon / 20 title / 16 padding; dashboard 48 / 16 / 32-24. **Canonical per platform:** 64/20 mobile; 48/16 desktop.
8. **Toast.** Mobile full-width bottom 112; dashboard max 520 bottom 24, max three. **Canonical per platform;** both never carry the only money outcome.
9. **Skeleton.** Mobile page/list/home/profile/ticket shapes; dashboard table/card/stat shapes. **Rule: content-shape per platform.**
10. **Search.** Both screens use 44; the mobile base rule says 48. **Canonical: 44 both;** the mobile base is the recorded drift.
11. **Avatar.** Mobile 32/36/44/58/62; dashboard 28/32/40/48. **Canonical per platform;** mobile keeps its chrome sizes.
12. **Data table.** Desktop only; no mobile table component. **Rule: desktop-only.**
13. **Badge / count.** Mobile 24; dashboard 20. **Canonical per platform:** 24 mobile; 20 desktop.
14. **Toolbar / pager.** Standalone desktop 64/52 with 40 compact controls; no mobile equivalent. **Rule: desktop-only.**
15. **Focus ring.** Dashboard has `0 0 0 2px surface, 0 0 0 4px accent`; the mobile board does not define a separate ring. **Canonical: desktop focus ring; mobile needs a documented focus treatment before keyboard/accessibility sign-off.**

## C. Decision rule

- Shared primitives (button 48/12, field 56/12, accent, status colours, radius scale) are one system.
- Mobile 24 status chip, 320 dialog, bottom sheet, bottom nav and 18 line money are the mobile rules.
- Dashboard 28 chip, 390/470 dialog, drawer, side nav, table and focus ring are the desktop rules.
- Any future change to these values is a design decision, not a cleanup; record it in `08-open-questions.md` until approved.
