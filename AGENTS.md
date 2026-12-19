# PlaySpot Mobile: agent engineering guide

## Permanent principal engineering policy
Follow [the owner's principal engineer directive](docs/PLAYSPOT_PRINCIPAL_ENGINEER_DIRECTIVE.md)
alongside all existing rules in this file. Own cross-stack outcomes, implement and
verify complete authorized features, preserve financial/security contracts and
handover evidence, and continue bounded stages without waiting for another prompt.
The owner's instructions and existing Production, deployment and push boundaries
take precedence; this policy does not authorize expanding release scope.

## Permanent agent continuity — keep the handover meaningful
Before PlaySpot engineering work, read the current snapshot and relevant evidence
in [the canonical agent handover](docs/ANTIGRAVITY_FINAL_CODEX_HANDOFF.md), then inspect
actual affected Git state and repository guidance. Reuse verified context instead
of repeating broad audits. Update that same handover when a task changes
architecture, backend/client contracts, financial/security behavior, or release
gates (commits, actual checks, decisions, blockers, and precise next action).
**Do not require a handover or doc update for cosmetic, formatting, lint, copy,
or minor UI-only changes.** Preserve history; separate IMPLEMENTED, TESTED,
INTEGRATED, DEPLOYED and ACCEPTED. Local/CI success is not deployment or
authenticated UI acceptance. Keep local-only evidence explicit when remote
delivery is blocked; do not create competing handovers or documentation-only
deployment-triggering pushes.

Current boundary (1 November 2026): no Production Supabase or Hosted Staging
connections, including read-only; no hosted migrations/ledger repair, main/release
PR merges, Production deployment or Play publication. Vercel metadata investigation
is read-only. The owner's current project screenshot verifies Production tracks main
and Preview tracks unassigned branches, superseding the earlier verbal dev report.
The owner subsequently verified PROJECT Supabase/PostgreSQL variables as
Production-only and the complete Flutter-only build command without dart-defines.
Focused source review confirms empty config defaults and a guard before Supabase
initialization. The owner reauthorized ONE reviewed Dashboard dev push/automatic
Preview only; delivered source is 11d0c740, with final CI/deployment evidence in
the canonical handover. Connected Preview acceptance remains blocked without an
explicit isolated compatible backend; no hosted backend/settings changes authorized.

Latest dev-delivery continuation: reviewed Mobile dev 50cc1ce2 was normally pushed
and independently confirmed before the owner's subsequent no-further-push instruction.
This includes the local-only Storage/Edge tooling and canonical handover; no hosted
migration/deployment ran. The later Dashboard source-only Preview delivery does not
authorize hosted authentication, financial acceptance or further deployment pushes.
See the current task record in docs/ANTIGRAVITY_FINAL_CODEX_HANDOFF.md for exact CI
and delivery state; do not mistake historical source-only checkpoints for deployment.

## Current dev consolidation scope — 31 October 2026
The latest owner directive supersedes earlier rollout authorization: local isolated dev consolidation only; no Production or hosted Staging connections, hosted changes, deployments, main changes or release PR merges. Preserve user edits, keys, disks and recovery assets. Dashboard dev push triggers Preview and requires fresh approval for its exact commit/effects.

Use risk-based verification: inspect cosmetic changes; focus tests on changed behavior/contracts; use real isolated authorization, concurrency and accounting checks for financial/Auth/database work. Group related changes, reuse exact unchanged evidence, and run broader checks only at the combined integration gate. Do not create tests for colors/constants, repeatedly rerun successful unchanged suites, refactor unrelated code or produce duplicate inventories. Efficiency must never weaken financial/security/recovery checks. Current bootstrap and evidence: tooling/dev-stack/README.md and docs/audits/DEV_CONSOLIDATION_20261031.md in the canonical Mobile repository.

## Current owner destination — 31 October 2026
Latest recovery clarification: no verified Production backup exists. Do not connect to Production or modify/create its backup configuration until the owner explicitly authorizes a supported backup acquisition or a valid independent candidate is available for isolated verification. The pending owned export client was stopped; no migrations/deployment follow. See docs/audits/BACKUP_RECOVERY_INVENTORY_20261031.md. This restriction supersedes the earlier conditional rollout authorization below.

The final destination is the real PlaySpot system. The owner authorizes Production rollout only after verified backup/recovery, effective-schema compatibility, correct ordering, combined tests and compatible clients. Local acceptance is verification infrastructure, not a separate final app. Integrate reviewed source into dev, promote through the actual main/release process, and preserve all unrelated work. Google Play publication is excluded. See docs/audits/PRODUCTION_INTEGRATION_20261031.md for current evidence, the forward refund-audit fix and unresolved recovery/rollout gates. Historical Draft or Production prohibitions below are dated evidence; current explicit owner scope takes precedence, while unverified safety conditions remain blocking.

This is the single source of agent guidance for the Flutter mobile repository. User instructions and verified product requirements take precedence. Apply these rules to code you touch; improve unrelated legacy code in focused follow-up changes.

## Diagnose and respect the existing contract

- Trace the real flow before editing: widget → Cubit/state → use case or repository → data source → Supabase RPC/table → RLS → response. Follow the layers that actually exist for the feature.
- Reproduce bugs and identify whether the cause is mobile, Dashboard, or backend. Inspect existing tests and the Dashboard's use of shared server contracts before changing them. State the invariant and fix it in the owning layer.
- Keep public models, RPC payloads, database behavior, routes, and cache semantics stable unless the task requires a coordinated change. Verify route names and parameters before adding navigation.
- Make focused changes. Check for an existing implementation before creating a new helper, model, file, or dependency.

## Architecture, SOLID, OOP & reusable code (Team-Lead bar)

Write code as a senior Flutter Tech Lead: clean, minimal, modular, and impossible to misread.

- **Clean Architecture boundaries:** Widgets present data and capture input; Cubits manage state and orchestration; domain services/use cases hold single business rules; repositories expose domain-facing contracts and caching; data sources handle I/O and DTO↔Entity mapping. Keep dependencies pointing strictly inward (`presentation → domain ← data`). Register implementations through the existing feature GetIt modules and remove dead registrations.
- **SOLID principles (pragmatic, zero over-engineering):**
  - **SRP (Single Responsibility):** One public class per file, one clear reason to change. Screens compose layout only — never put formatting math, business branching, or side effects inside `build()`.
  - **OCP & LSP:** Extend widget/domain variants via typed `enum` / `sealed` types, named constructors, or composition rather than sprawling `if/else` chains or inheritance hierarchies that violate parent contracts.
  - **ISP & DIP:** Depend on abstract interfaces and narrow callbacks (`VoidCallback`, `ValueChanged<T>`). Reusable `lib/art_core/` widgets MUST remain 100% domain-agnostic (never import feature Cubits, models, or repositories).
- **OOP & Flutter idioms:**
  - Prefer composition over inheritance, `@immutable` value objects/states with `Equatable` + `copyWith`, and exhaustive Dart 3 `switch` expressions on enums/sealed types.
  - Extract repeated or complex UI subtrees into focused `const` private `StatelessWidget` classes (`_SectionCard`) instead of giant `_buildX()` helper methods so Flutter can short-circuit rebuilds cleanly.
  - **Zero Force-Unwrapping (`!` ban):** Never use the null-assertion operator (`value!`) in production `lib/` code. Use local variable promotion (`final x = value; if (x != null) ...`) or explicit `??` fallbacks. (Boolean negation `!flag` is unrestricted.)
  - **Lifecycle hygiene:** Every `FocusNode`, `TextEditingController`, `ScrollController`, `AnimationController`, `Timer`, and `StreamSubscription` owned by a widget/Cubit MUST be safely updated in `didUpdateWidget` (never declare swappable nodes `late final`; never dispose caller-owned nodes/controllers) and disposed in `dispose()`/`close()`.
- **Design patterns (apply where natural, never ceremonially):** Repository + Cache-First Strategy, Factory / Named Constructors for variants (`KazmoAlert.warning(...)`), Adapter/Mapper at the DTO↔Entity boundary, Observer via targeted `BlocBuilder`/`BlocSelector` with explicit `buildWhen`/`listenWhen`.
- **Naming & contracts:** Reuse an existing component/helper when it represents the same behavior or invariant. Do not create abstractions for a single simple case, duplicate implementations, giant interfaces, or placeholder methods. Preserve repository contracts for errors, nullability, ownership, and side effects; avoid `Either<String, T>` when a `Failure` type exists, and never leak raw Supabase errors through domain APIs. Use `snake_case.dart`, Dart `PascalCase` types, and `camelCase` members. Declare directly imported packages in `pubspec.yaml`.

## Server authority and security

- Supabase owns booking conflicts, hold validity, prices, payments, permissions, inventory, loyalty, and lifecycle transitions. Client availability and totals are previews. Validate input on the client for usability and enforce the rule again on the server.
- Keep Mobile and Dashboard aligned on the same server contract. Review RLS, grants, role scope, concurrency, idempotency, and transitions when changing an RPC or schema. Never put a service role key or other secret in client code.
- Prefer invoker privileges and RLS. Use `SECURITY DEFINER` only when justified, with actor and resource authorization, a safe `search_path`, and narrow execute grants. Do not force it to work around a client query without reviewing the permission boundary.
- Verify columns and indexes before queries. Paginate growing lists. Use caching for heavy reads where it helps, invalidate after writes, and prevent older cache results from replacing newer realtime state. Keep auth scoped caches separate and clear them on logout.
- Treat production data as live. Test destructive and concurrency cases in staging or isolated fixtures; apply only reviewed new migrations, never replay old migrations on production.

## Mobile UI, KAZMO Design System v2 & localization

These rules govern all UI work on `ui/build` and supersede older pre-KAZMO styling habits.

- **Brand & typography:** Product name is **KAZMO**. Use `Tajawal` for **both** Arabic and English UI text via `AppText` (never raw `Text(...)` outside `AppText` itself). Arabic keeps the exact same font size and weight as English, adds `+2 px` line-height, and uses `0` tracking (`text-transform: none` on overlines) — no `×1.12` scaling or `400→500` weight bump. `Orbitron` is strictly for the `KAZMO` wordmark (`LogoWidget`), with `K` always to the left of `AZMO` (`TextDirection.ltr`) in both locales.
- **Tokens only (unscaled logical px):** Every color, typography role, radius (`4, 12, 16, 20, 24, 999`), spacing (`4, 8, 12, 16, 20, 24, 32, 48`), component dimension, elevation (`shadowCard: none`, `shadowNav: none`, `shadowBar`, `shadowDialog`, `focusRing`), and motion (`<= 200 ms` transitions; `1.4 s` shimmer gated by `AppMotionTokens.shouldAnimateShimmer`) MUST come from `lib/art_core/theme/app_*_tokens.dart`. Do NOT use ScreenUtil (`.h`, `.w`, `.r`, `.sp`) on new/updated KAZMO tokens or widgets. The 6 `hero-*` tokens are **frozen** until approved hero artboards exist. Zero raw hex literals (except documented brand constants `#0B0C10`, `#1877F2`, `#E60000`) and zero `BorderRadius.circular(<literal>)`.
- **Single Component Architecture:** Always use the standardized `lib/art_core/widgets/` primitives (`AppButton`, `AppTextField`, `PlaySpotSurfaceCard`, `PlaySpotStatusPill`, `PlaySpotFilterPill`, `PriceWidget`, `LogoWidget`, `KazmoAvatar`, `KazmoAppBar`, `KazmoBottomNavigation`, `StickyBottomBar`, `KazmoSegmentedControl`, `KazmoTabs`, `KazmoToggle`, `KazmoStepper`, `KazmoListRow`, `KazmoSummaryRow`, `KazmoTimeline`, `KazmoAlert`, `KazmoCountdownBanner`, `KazmoProgressBar`, `HomeSearchBar`, `AppDialog`, `AppBottomSheet`, `GameHudToast`, `AppStateView`, `PaymentReceiptPickerCard` / `KazmoUploadBox`, `LoungeCard`, `SearchLoungeCard`, `KazmoTierCard`, `KazmoStatTile`, `KazmoSkeleton`). Direct usage of raw `ElevatedButton`, `OutlinedButton`, `TextButton`, or duplicate local widgets is prohibited.
- **Operational honesty in UI:** Numerals/prices/codes MUST render as Western tabular digits inside `Directionality(textDirection: TextDirection.ltr, ...)`. Never recalculate totals in widgets; always show both struck original and discounted figures; hide the tax row when `tax == 0`; show unavailable booking durations as disabled with reason (never hidden); keep booking status and payment status separate; never display a QR or booking code before lounge confirmation; root tabs have no back button.
- **Localization & RTL/LTR safety:** Put all user-facing copy in `AppStrings` and `assets/translations/{ar,en}.json` (Egyptian colloquial Arabic for user-facing copy, MSA only for legal strings; error pattern `مش قادرين نجيب X`). Backend-supplied names remain data. Always use directional properties (`EdgeInsetsDirectional`, `AlignmentDirectional`, `PositionedDirectional`).
- **Accessibility & responsiveness:** Every tappable control MUST have a minimum `48×48` logical px hit target even when visual chrome is smaller, a visible `focusRing` on keyboard focus, and `Semantics` labels on icon-only controls. Respect `SafeArea`, keyboard insets, `MediaQuery.disableAnimationsOf(context)`, and phone/tablet layouts.
- **State & rebuild discipline:** Bind every form field. Handle loading (shaped skeleton), empty, error, retry, offline, cancellation, and repeated taps visibly. Never show a success message for a failed mutation, and never auto-retry in `BlocListener`. Scope `BlocBuilder`/`BlocSelector` to leaf widgets with explicit `buildWhen`/`listenWhen`; never wrap a `Scaffold` in a `BlocBuilder`; never fetch in `build()`. Repository/data source owns Supabase Realtime channels; Cubit owns its stream subscriptions.
- **Cleanliness:** Do not log tokens, PII, auth sessions, or secret values. Remove temporary debug code and commented-out dead paths.

## Verification

- For bugs: reproduce → identify root cause → fix in the owning layer → add a meaningful regression test → verify. For new behavior, test the important business rule and authorization or concurrency where relevant.
- Use isolated fixtures or mocks for tests that could mutate live data. Network backed tests are allowed only when an isolated environment exists.
- Run `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze --fatal-infos`, and relevant `flutter test` suites when available. Report what ran and what could not run. Wait for CI before claiming CI verification.
- After substantive contract, architecture, security/financial, or release-gate changes, update the canonical handover (`docs/ANTIGRAVITY_FINAL_CODEX_HANDOFF.md`) with its current commit, verified checks, and remaining blockers. Skip doc/handover updates for cosmetic, formatting, lint, or minor UI changes. Keep this guide current when architecture or product direction changes; do not turn unverified plans into facts.

## REQUIRED FIRST READ — CROSS-STACK SYSTEM ATLAS

Before a feature, UI/UX, data-flow, pricing, session, offline, security, or integration change, read **[docs/PLAYSPOT_SYSTEM_ATLAS.md](docs/PLAYSPOT_SYSTEM_ATLAS.md)**, then verify current `dev`, overlapping PRs, and the owning source/tests. The atlas is a dated map, not evidence that a Draft PR is merged or a database function is deployed. This `AGENTS.md` remains authoritative for repository-specific engineering rules.

## Verified financial contract update (25 October 2026)

The authorized schema-only snapshot was restored into a disposable PostgreSQL 17 container and matched 3,607/3,607 target catalog fingerprints before Draft migrations. The exact-schema fixture reproduced a canonical cash receipt deadlock under different operation IDs, a Dashboard discount committed before failed legacy collection, and missing discount metadata in `payments`. The Draft atomic cash checkout migration and isolated tests address these server paths; the Dashboard still calls the split legacy flow. Keep the migration Draft until Dashboard/Mobile compatibility, refunds, shift reconciliation and production recovery gates are verified. See [the exact-schema evidence](docs/audits/PLAYSPOT_ATOMIC_CASH_CHECKOUT_EXACT_SCHEMA_20261025.md).

The Draft checkout now accepts `p_amount_minor=NULL` to collect the authoritative remaining balance after discount, while explicit positive integer minor units remain available for partial collection. Its persisted receipt fingerprints the request and prevents replay with changed values. In the disposable exact-schema database, full settlement after an earlier partial receipt, lost-ACK replay, blind shift close and post-close rejection passed. No booking-cash refund/reversal RPC was found in the effective schema; do not claim refund accounting is verified. Dashboard integration remains a separate Draft change; deploy backend before any client invokes the new RPC, and do not deploy either without the owner's specific approval and recovery checks.

The old `complete_booking_payment` returns an idempotent response after a fully paid canonical receipt, but fails with `CASH_LEDGER_REQUIRES_CANONICAL_COLLECTION` after a partial canonical receipt. Exact-schema tests confirm no new ledger movement on that failure. Treat still-open legacy Dashboard clients as an explicit rollout/recovery blocker; do not describe backward compatibility as complete.

The owner's authoritative payment model uses manual InstaPay/wallet verification, optional cash, a small configurable reservation deposit or no-deposit cash booking, and final settlement after play. Never equate a submitted transfer proof with collection or session completion with a paid bill. An isolated synthetic future manual-transfer approval for 100.00 currently marks the full 100.00 paid and posts 100.00 to both payment and shift ledgers before play; the existing cash collector cannot then mix in cash. This is a release blocker requiring a coordinated deposit and mixed-method ledger design, not a safe one-line migration. See the exact-schema cash checkout evidence.

## Draft owner permission boundary (25 October 2026)

The effective schema let managers directly edit their own permission overrides, bypass role-template RPC checks with direct table DML, and self-promote through `lounge_staff`. A separate Draft migration revokes those writes, adds owner-controlled per-user overrides, a branch-scoped permission read and a protected audit trail, and limits manager delegation to permissions they hold. The isolated exact-schema authorization test passed 3/3 runs; the atomic checkout suite passed all 12 groups after this migration. Dashboard Draft PR #84 supplies per-employee controls; the full approval catalogue remains open. See [owner permission evidence](docs/audits/PLAYSPOT_OWNER_PERMISSION_BOUNDARY_20261025.md).

## Draft pre-session transfer guard (25 October 2026)

The effective backend quotes a future reservation deposit, but legacy `approve_manual_booking` calls full `complete_booking_payment` and records the entire expected price as collected before play. The separate Draft guard migration rejects that premature full manual-transfer entry, including direct legacy checkout, without altering existing rows. Exact-schema rollback-only synthetic tests pass, but old clients then cannot approve pre-session transfers. Keep this guard Draft and **never deploy it alone**. A verified-deposit ledger, mixed-method cash settlement, refunds/reversals, client updates and authenticated browser validation are still required. See [pre-session transfer evidence](docs/audits/PLAYSPOT_PRE_SESSION_TRANSFER_GUARD_20261025.md).

A rollback-only cancellation probe on the rebuilt 3,607/3,607 isolated schema found that `cancel_my_booking` changes a backend-paid future booking to `cancelled` while `payment_status=paid`, the completed payment and shift collection remain unchanged, and a cancellation/audit event is written. This is no proof of refund or forfeiture; never infer return of manual funds from booking status. The synthetic payment was not an externally verified bank transfer. Owner-configured refund policy, return confirmation and append-only reversal accounting remain release gates.

The owner has specified branch-level refund deadline and percentage configuration. Cancellation alone must not imply money was returned. An additional migration in this Draft blocks the legacy destination RPC from offering the entire expected price again after a recorded deposit; it is not a final settlement path and cannot be deployed without coordinated client and mixed-method ledger work.

## Draft canonical booking movement foundation (26 October 2026)

`private.booking_money_movements` is a Draft ledger for method-specific verified collections and actual refunds. The Draft has an authorized manual deposit attestation RPC and a movement-backed cash writer used by canonical atomic checkout. A payment guard prevents legacy `approve_manual_booking`/`complete_booking_payment` from treating a required deposit as full collection or overwriting movement-backed aggregates; old Dashboard tabs fail closed until updated. Isolated rollback-only fixtures proved EGP 20 verified electronic deposit plus EGP 130 cash settlement with two movements, two shift entries, EGP 150 gross and EGP 22.50 commission. The aggregate `payments` row remains unique by booking and uses `mixed` only as a compatibility marker. Payouts, actual refunds, clients and historical records still require integration. Do not merge or deploy this Draft alone, infer historical collection methods, or treat synthetic fixture success as full financial validation. Follow [the movement audit](docs/audits/PLAYSPOT_CANONICAL_BOOKING_MOVEMENTS_20261026.md) and coordinate with cash checkout, payout, refund and client Drafts.

The manual deposit RPC accepts only lounge-held funds from a lounge cashier. Platform-held transfers require a separately authorized platform-finance verifier and must not be confirmed from a customer screenshot or a cashier without account access.

Mobile booking badges recognize backend `partial` and legacy `partially_paid` as partially paid, and display `mixed` as transfer plus cash. These labels do not prove a completed refund, payout or real transfer.

## Draft branch refund policy (26 October 2026)

The product owner chose a refund deadline and percentage configured by each branch owner. The Draft backend stores immutable policy versions and snapshots the version on new bookings. Eligibility uses server timestamps and never implies that cash or transfer funds were returned. Historical bookings without a snapshot require manual review. Do not deploy the policy alone; actual refund obligations, verified manual return movements, client presentation and payout/shift reconciliation remain required. See [the branch refund policy audit](docs/audits/PLAYSPOT_BRANCH_REFUND_POLICY_20261026.md).

## Current dev transfer checkpoint (26 October 2026)

Backend/Mobile financial and owner-permission source from PRs #84–#88 was merged into `dev` by PR #89, but no hosted Supabase migration was applied by that source merge. Dashboard Preview isolation PR #85 was merged into its `dev`; Dashboard cashier and employee-permission PRs #83/#84 remain Draft. For the exact verified commits, local worktrees, APK, tests and outstanding Auth/financial blockers, read [the final Codex handoff](docs/ANTIGRAVITY_FINAL_CODEX_HANDOFF.md), then verify current remotes because this checkpoint can age.

## Dedicated local acceptance runtime (30 October 2026)
Canonical preparation and current evidence are in tooling/local-supabase/README.md. A separately imported PlaySpotAcceptance20261030 WSL distribution has a verified new BasePath, daemon ID, data-root and containerd root; never substitute a new context on the old Docker daemon. Financial migration manifests are review candidates only, not a replay list. Local opt-in PLAYSPOT_LOCAL_ACCEPTANCE validates the exact loopback API before Firebase initialization, disables external push/Crashlytics/font-fetch initialization, and keeps normal builds unchanged. It does not prove every feature is egress-safe or constitute authenticated acceptance. Keep .env.isolated.json and private CLI status/account files out of Git. Historical payout counts are 32 before aa8628f4 and 35 after its three additional races; see the hashed log reconciliation.

Local acceptance is opt-in and exact-loopback/public-key only. Native builds also require -PlocalAcceptanceBuild=true to disable Firebase before Dart and use the .local application ID. Preserve ordinary builds and keep synthetic credentials outside Git. See tooling/local-supabase/README.md and docs/audits/LOCAL_AUTH_ACCEPTANCE_20261030.md; real-stack refund audit prerequisites are currently a confirmed blocker, despite historical fixture success.
## Verified financial contract work (25 October 2026)

A schema-only export of the authorized PlaySpot target was restored into a disposable Supabase PostgreSQL 17 container. After isolated ACL and extension-owned trigger reconciliation, all 3,607 public/private catalog fingerprints matched the target. The export and customer-free fixture stay outside Git. The restored contract reproduced partial Open Time collections incorrectly classified as `unpaid`, a canonical cash receipt rejected by the legacy checkout RPC, and a Dashboard discount committed before that checkout failure. Keep financial migrations Draft until exact-schema actor, concurrency, refund, ledger and Mobile/Dashboard integration tests pass; do not alter production without a restorable backup, recovery plan, compatibility check and explicit approval for the specific change.
