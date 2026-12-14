# KAZMO UI handoff — start here

This folder is the UI source of truth for the Flutter build. It gathers the approved
mobile board, the mobile and dashboard component sets, the platform tokens, the product
rules, the screen indexes and the open decisions. Nothing here is a redesign.

## Read order

1. `01-brand.md` — name, fonts, lockup status, accent values.
2. `02-tokens.md` — the merged colour, type, radius, spacing, elevation and motion list.
3. `03-product-rules.md` — the rules the UI must not contradict.
4. `04-components/mobile.md` — the 25 general mobile components, the 13 local components and the coverage summary.
5. `04-components/dashboard.md` — the 27 dashboard components and the coverage summary.
6. `05-screens/mobile-index.md` — all 36 mobile screens, artboards, states and components.
7. `05-screens/dashboard-index.md` — all 36 dashboard routes; screen artboards are not built.
8. `06-drift-and-decisions.md` — the 10 mobile drift cases and the 15 mobile-versus-dashboard differences.
9. `07-build-plan.md` — the block order. One block per run, one draft PR per block.
10. `08-open-questions.md` — what cannot be built past yet.

## Five hard rules

1. **Presentation only.** Do not change business logic, a query, a migration, a
   validation, a price calculation or a state machine. If a UI change would require one,
   stop and say so instead.
2. **No new design.** Every colour, radius, size and spacing comes from `02-tokens.md`.
   If a value is missing, stop and record it in `08-open-questions.md`. Do not invent one.
3. **Do not touch the database, the hosted Supabase project or any migration.**
4. **One block per run, one draft PR per block, never a merge.**
5. **Clean code.** Follow the repo's existing structure and conventions, one concern per
   change, no dead code, no commented-out blocks, no reformatting of files you did not
   need to touch, and no logic change hidden inside a UI change.

## Build rule in one line

Read the whole folder, then build Block 0 in a separate run; do not start Block 1 in the
same run. The board and these document copies are reference, not editable inputs.
