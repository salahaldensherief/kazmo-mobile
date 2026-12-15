# KAZMO / PlaySpot — Truth Pass (`10-truth.md`)

**Generated:** 2026-12-15  
**Scope:** Full read of `lib/` (16 features, 32 routes, cubits, datasources, models, `assets/lang/ar.json`) and `supabase/` (`baseline/00000000000000_baseline_schema.sql`, `schema/public_schema_snapshot.json`, `migrations/2026*.sql` through `20261207160100`, and `functions/`).  
**Rule:** If the UI disagrees with Postgres, the UI is wrong until proven otherwise. Backend defects found during this pass are explicitly labeled `[BACKEND DEFECT]` and left untouched here.

---

## 1. THE BUSINESS IN ONE PAGE

KAZMO (repo/package `playspot`) is a booking, live-session, canteen, loyalty, and tournament platform for gaming lounges in Egypt, priced in **EGP** with **0% tax**.

- **Who pays:** Customers book gaming rooms/stations (fixed duration or walk-in open time), add extra controllers and canteen items/combos, extend live sessions, and enter paid tournaments.
- **How money moves (NO in-app card gateway):** Customer mobile checkout (`create_my_booking_checkout`) accepts **only** `'cash'` (pay at the lounge) or `'manual_transfer'` (external transfer such as Vodafone Cash or InstaPay, requiring a sender wallet phone and a private storage receipt uploaded via `attach_my_booking_receipt`). Tournament entry fees are also offline/manual (`instapay`, `vodafone_cash`, `cash`). There is no card processor and no card data anywhere in the system.
- **Who holds the money (`funds_holder`):** Every collected payment is recorded in the append-only ledger `private.booking_money_movements` in **piastres** (`bigint`, EGP × 100) with `funds_holder` = `'lounge'` or `'platform'`. Cash is always held by `'lounge'` (`booking_money_movement_cash_custody`). Manual transfers verified by lounge staff are `'lounge'`; transfers verified by a super admin into platform custody are `'platform'`.
- **Who gets paid & platform cut:** The platform takes a hardcoded **15% commission** (`private.platform_commission_rate() = 0.15`). If `'platform'` holds the funds, the platform owes the lounge `net_to_lounge_minor = amount_minor - commission_minor`. If `'lounge'` holds the funds (cash or lounge-direct transfer), the lounge owes the platform `-commission_minor`, deducted from future payouts.
- **What the platform is responsible for when something goes wrong:**
  - **Double booking:** Prevented in Postgres via advisory locks on `acquire_booking_hold` and the GiST exclusion constraint `bookings_room_booking_period_excl`.
  - **Price drift between booking and checkout:** Re-quoted server-side on commit; drift fails with `CHECKOUT_PRICE_CHANGED` (`P0409`).
  - **Unpaid transfer abandonment:** Auto-cancelled by cron (`playspot-cancel-expired-pending-transfers` every 5 min) ONLY when `receipt_url IS NULL`. If the customer uploaded a receipt, the system **never** auto-cancels; it flags `needs_manual_review = true` and alerts the lounge owner.
  - **Refunds:** Never automatic. Every refund is a two-step manual workflow (`private.booking_refund_requests`: `approved_pending_return` → `completed` with `return_payment_method` + `evidence_reference`), governed by the branch's immutable snapshotted refund policy (`refund_policy_version_id`).
  - **Overdue sessions & cashier shifts:** Overdue `in_progress` sessions are **never** auto-closed; cron alerts customer and staff at end, +15m, and +60m. Cashiers cannot close a shift while any `in_progress` session remains open (`OPEN_SESSIONS_MUST_CLOSE_FIRST`).

---

## 2. THE FEATURE MAP (16 Features + Router)

| # | Feature (`lib/features/`) | What a user is trying to do & what the app actually does | Status |
|---|---|---|---|
| 1 | `splash` | Bootstraps app, checks `app_status` (4s timeout) + 1100ms delay, routes to maintenance/force-update/soft-update/home/onboarding/sign-in. Ignores `app_status` announcement fields. | **Shipped** |
| 2 | `onboarding` | 3-slide intro; writes `isFirstTime = false` to `PreferenceManager` and routes to `/signIn`. | **Shipped** |
| 3 | `app_status` | Reads `app_status` table + realtime stream for maintenance/update gates. `AppStatusRuntimeGuard` is **dead code** (never mounted), so mid-session maintenance/force-update changes never fire until navigation. | **Partial** |
| 4 | `auth` | Email/Google/Facebook sign-in/up, signup OTP, forgot-password recovery, complete-profile, banned screen, delete-account. Fake `Remember me` checkbox; forgot-password kicks user back to email on OTP/reset failure; sign-in never reads `profiles.is_banned`/`profiles.phone`. | **Partial** |
| 5 | `main` | 3-tab root shell (`Home`, `My Bookings`, `Profile`) + floating bottom nav + global listeners. `ValueKey(index)` destroys state on route tab switch; maintenance banner ignores locale. | **Shipped** |
| 6 | `home` | Discovers lounges via `discover_lounges` RPC, city pills, activity filters, GPS tracking, live-session banner. Fetches `promotions` & `tournaments` into state but **never renders them**; load-more shimmer never triggers; offline cache fallback discards cached result. | **Partial** |
| 7 | `search` | Text search + open-now + sort via `discover_lounges` (capped at 100 rows). City, activity, and distance filters run client-side only; unlocalized English activity keys; wrong empty-state button label. | **Partial** |
| 8 | `lounge_details` | Views lounge hero, facts, amenities, date strip, rooms, room details (dialog + deep-link page), canteen offer sheet, reviews. Fake `playersCount` stepper; booked `nextSlot` shows booked start time; Single/Multi toggle doesn't update standard/VIP room price; `RoomModel.toJson()` strips promos; deep-link drops room selection. | **Partial** |
| 9 | `favorites` | Lists/toggles saved lounges via `favorites` table. Raw `lounges(*)` join lacks `distance_km` and `promotions`; unfavoriting flashes full-screen skeleton. | **Shipped** |
| 10 | `booking` | Picks date, duration, activity/play mode, start slot, joins waitlist, acquires 10m hold via `acquire_booking_hold`. **"Open Time" chip is a fake fixed booking up to 12h**; multi-room & activity bookings skip server quote RPC; duration-limit reason prints selected duration instead of max duration. | **Partial** |
| 11 | `checkout` | Server-quoted summary (`quote_my_booking_checkout`), voucher apply, Vodafone Cash / InstaPay / Cash selection, transfer proof sheet (30m hold), booking creation (`create_my_booking_checkout`), receipt attach (`attach_my_booking_receipt`). Addons/controllers missing from summary; deposit shown as fake discount; copy lies about "card details"; rejected dialog retry/back actions mismatch copy. | **Partial** |
| 12 | `my_bookings` | Lists up to 100 bookings in 3 tabs, cancels via `cancel_my_booking`, shows timeline/receipt, uploads receipt, quick-rebook. **`in_progress` (LIVE) bookings are placed in "Past" tab and labeled "Completed" with a "Rebook" button**; partial-payment balance and transfer expiry hidden. | **Partial** |
| 13 | `active_session` | Live session timer synced to `server_now_utc`, canteen ordering (`place_canteen_order`), staff call, extension request, post-session review. **90-min extension option is labeled "30 min"** and never quoted; duplicate toasts/dialogs replay on realtime updates; cancelled sessions show "Completed" + "Rate Experience". | **Partial** |
| 14 | `profile` | Profile, edit profile/location/avatar, loyalty tier & missions, redeem points, points history, vouchers, notification settings, support ticket, legal policies. Redeem dialog shows stale/empty voucher code; dead "Payment Methods" row; notification settings save errors silently swallowed. | **Partial** |
| 15 | `notifications` | Paginated notifications, unread badge, realtime inserts, mark-read. Tap handler ignores `NotificationRouter` and dumps `canteen`/`staff`/`system`/`kyc`/`active_session` onto `MyBookings`; UTC dates formatted without `.toLocal()`. | **Partial** |
| 16 | `tournaments` | Feed, details, bracket/prizes, free registration, check-in, withdraw, live match, history. **Paid registration is completely dead (silent no-op)**; match screen assumes every viewer is Player 1; dispute proof image is discarded; payment sheet discards sender/ref fields. | **Partial / Broken** |

**Router summary (`lib/art_core/router/app_router.dart`):** 32 `GoRoute`s. `_protectedRoutes` guards booking/checkout/myBookings/profile/tournaments/activeSession/favorites/notifications, while `home`, `search`, `loungeDetails`, `roomDetails`, `allReviews`, `termsAndConditions`, `helpSupport` are public. `evaluateRedirect` skips maintenance checks when `user == null` and has no `forceUpdate` redirect (only checked on Splash).

---

## 3. THE DATA TRUTH

### 3.1 Core Tables, States, Transitions & Functions

#### Bookings & Holds
- **Tables:** `booking_holds`, `bookings`, `booking_items`, `booking_time_segments`, `booking_waitlist`.
- **`bookings.status` (`booking_status`):** `pending` → `upcoming` → `in_progress` → `completed`. Terminal alternatives: `cancelled`, `rejected`. (`expired` exists in the enum but **all expiry workers set `status = 'cancelled'`** because `bookings_room_booking_period_excl` excludes only `{cancelled, rejected}`.)
- **`bookings.confirmation_status`:** `'confirmed'`, `'pending_confirmation'`, `'rejected_by_lounge'`, `'expired_unconfirmed'`.
- **`bookings.payment_status` (`text`):** `'unpaid'`, **`'partial'`** (note: RPCs write `'partial'`, NOT enum `'partially_paid'`), `'paid'`, `'refunded'`.
- **Customer RPCs:** `acquire_booking_hold`, `release_booking_hold`, `quote_my_booking_checkout`, `create_my_booking_checkout`, `attach_my_booking_receipt`, `cancel_my_booking`, `get_booking_timeline_for_customer`, `join_booking_waitlist`, `cancel_booking_waitlist`.
- **Staff RPCs:** `confirm_future_booking_request`, `reject_manual_booking`, `start_booking_session`, `complete_booking_session`, `collect_booking_cash_partial`, `verify_booking_deposit_transfer`.

#### Active Sessions, Extensions & Canteen
- **Tables:** `bookings` (`status = 'in_progress'`), `private.booking_extension_receipts`, `canteen_orders`, `canteen_order_items`, `extras`, `canteen_combos`, `upsell_rules`, `client_requests`.
- **Extension states (`bookings.extension_status`):** `'none'` → `'pending'` → `'approved'` | `'rejected'`.
- **Key rule:** Approving an extension (`approve_booking_extension` / `extend_booking_session`) increases `total_price`, downgrades `'paid'` → `'partial'` if cost > 0, and **does not** record a `shift_payment` (`shift_payment_recorded: false`). Open-time sessions cannot be extended (`OPEN_TIME_HAS_NO_EXTENSION`).
- **RPCs:** `get_active_session_details`, `quote_booking_extension`, `request_booking_extension`, `place_canteen_order`, `get_canteen_menu`, `get_upsell_suggestions`, `record_upsell_event`, `request_staff_assistance_for_booking`, `submit_lounge_review`.

#### Shifts, Payments, Refunds & Payouts
- **Tables:** `shifts` (`open` → `closed`), `shift_payments`, `shift_expenses`, `payments` (1-row-per-booking projection), `payouts`, `private.booking_money_movements` (append-only ledger in minor units), `private.booking_refund_requests` (`approved_pending_return` → `completed` | `cancelled`), `private.booking_refund_policy_versions`.
- **RLS:** Direct `INSERT`/`UPDATE`/`DELETE` on `payments`, `shift_payments`, `shifts`, `user_vouchers`, `points_transactions`, `referrals`, and all `private.*` tables is revoked from clients. Customer `bookings` writes are blocked by RLS; all mutations must go through `SECURITY DEFINER` RPCs.

#### Loyalty, Vouchers & Referrals
- **Tables:** `user_vouchers` (`active`, `used`, `expired`), `promotions`, `redemption_options`, `points_transactions`, `loyalty_levels`, `loyalty_missions`, `user_mission_progress`, `referrals` (`pending` → `completed`).
- **Earning truth:** Signup = **100 pts** (`award_signup_bonus`). Completed **AND** paid booking = **`GREATEST(1, ROUND(total_price / 10.0))` pts** (`trg_booking_completed_loyalty`). Review on completed booking = **15 pts** (`trg_award_points_on_review`). Referral (`claim_referral_code`, requires confirmed email) = **100 pts** referrer / **50 pts** referred.
- **RPCs:** `get_user_points_balance`, `get_points_transactions_page`, `redeem_points`, `get_my_vouchers`, `validate_voucher_by_code`, `get_loyalty_status`, `claim_referral_code`.

#### Tournaments
- **Tables:** `tournaments`, `tournament_prizes`, `tournament_participants`, `tournament_matches`, `tournament_payment_submissions`, `tournament_refunds`.
- **`tournaments.status`:** `published` → `registration_open` → `registration_closed` → `check_in_open` → `check_in_closed` (auto-advanced every 1 min by `playspot-tournament-clock-phases`) → `draw_completed` → `in_progress` → `completed` | `cancelled`.
- **`tournament_participants.registration_status`:** `pending_payment`, `waitlist`, `confirmed`, `checked_in`, `eliminated`, `expired`, `cancelled`, `withdrawn`, `no_show`.
- **`tournament_participants.payment_status`:** `unpaid`, `pending`, `paid`, `refund_pending`, `cancelled`.
- **`tournament_matches.status`:** `scheduled`, `in_progress`, `pending_confirmation`, `disputed`, `completed`, `cancelled`, `walkover`, `no_show`.
- **RPCs:** `get_visible_tournaments`, `register_for_tournament`, `submit_tournament_payment`, `check_in_tournament_participant`, `withdraw_from_tournament`, `submit_match_result`, `confirm_match_result`, `dispute_match_result`.

#### Profiles, Notifications & App Status
- **Tables:** `profiles` (`role` default `'user'`, `language IN ('ar','en')`, `is_banned`, `banned_reason`), `notifications` (50 allowed types via `is_allowed_notification_type`, 5-min dedupe triggers, `push_status`), `user_devices`, `notification_settings`, `app_status` (singleton `id = 1`).
- **RPCs:** `set_my_language`, `register_my_device_token`, `clear_my_fcm_token`, `get_notifications_page`, `get_unread_notification_count`, `mark_notification_read`, `mark_all_notifications_read`.

### 3.2 Money Truth
- **Currency:** **EGP**, rounded to 2 decimal places (`numeric(12,2)`) in public tables; **`bigint` minor units (piastres = EGP × 100)** in `private.booking_money_movements` and `collect_booking_cash_partial`.
- **Tax:** **0% (none).** No tax column or calculation exists anywhere in Postgres.
- **Fixed-booking formula (`private.build_my_booking_checkout_quote`):**
  1. Base rate: activity-specific rate (if `activity_id` set) else `rooms.hourly_rate_multi` (when `play_mode = 'multi'` and > 0) else `rooms.hourly_rate_single ?? hourly_rate`.
  2. Dynamic `pricing_rules` split across interval segments (`multiplier` / `percentage` / `fixed`), each segment rounded to 2 decimals → `v_priced_room_subtotal`.
  3. Extra controllers: `extra_controllers * extra_controller_price * duration_hours` (max 20 controllers).
  4. `original_subtotal = round(v_priced_room_subtotal + controllers_total, 2)`.
  5. Single best promo (room promo > lounge promo > legacy `lounges.has_discount`) applied **only** to `v_priced_room_subtotal` (never controllers or canteen).
  6. Canteen extras attached to primary booking (`round(price * qty, 2)`).
  7. Voucher (`discount_fixed` or `free_hour`) capped at `discounted_rooms_total + extras_total`, spilled across bookings in multi-room checkouts.
  8. `final_total = GREATEST(0, discounted_rooms_total + extras_total - voucher_discount)`.
- **Open-time formula (`complete_booking_session`):** `elapsed` clamped to `[minimum_minutes (30), max_minutes (720)]`, rounded **up** to `rounding_minutes (15)` via `CEIL`, times `effective_hourly_rate / 60`, rounded to 2 decimals, plus `addons_total - discount_amount`.
- **Component vs total columns on `bookings`:** `room_price` (original room + controllers before discount), `addons_price` / `addons_total` (kept in sync by `place_canteen_order`), `discount_amount` (promo + voucher share), `total_price` (net billable total). Collected/due truth comes from `private.booking_financial_amounts` (`balance_due_minor = NULL` for active open-time sessions).

### 3.3 Time Truth
- **Lounge-local wall clock (no timezone):** `bookings.date`, `start_time`, `end_time`, `booking_period`, `cashier_capacity_period`, and `booking_holds.start_at`, `end_at` are wall-clock values in `COALESCE(bookings.cashier_booking_timezone, lounges.timezone, 'Africa/Cairo')`.
- **UTC instants (`timestamptz`):** `created_at`, `updated_at`, `expires_at`, `actual_start_time`, `checked_in_at`, `open_time_started_at`, `open_time_closed_at`, `cashier_closed_at`, `manual_review_requested_at`.
- **Hold TTL:** Default **10 min**, server-clamped to **3–30 min** (`acquire_booking_hold`).
- **Pending transfer expiry (`private.compute_pending_transfer_expires_at`):** `LEAST(created_at + 24h, GREATEST(start_utc - 2h, created_at + 15m), start_utc)`.
- **What the app must display:** Always use server-projected `server_now_utc`, `scheduled_start_utc`, `scheduled_end_utc`, `open_time_started_at`, and `expires_at` converted to local time — never raw unshifted UTC strings or uncalibrated device clocks for live timers.

---

## 4. THE RULES (Backend-Enforced Constraints Every Screen Must Respect)

1. Only `'cash'` or `'manual_transfer'` is allowed in customer checkout — no card payment (`create_my_booking_checkout`, `22023`).
2. `manual_transfer` checkout requires a non-empty `p_sender_wallet_phone` (`create_my_booking_checkout`, `22023`).
3. Booking receipt path must be `<auth.uid()>/<booking_id>/...` and must NOT be an `http(s)://` URL (`attach_my_booking_receipt`, `42501`/`22023`).
4. Cannot book in the past (`acquire_booking_hold` / `create_my_booking_checkout`, `BOOKING_START_IN_PAST`).
5. Booking duration must be `> 0` and `<= 24h`, 1–20 rooms from the same active lounge, whole-minute boundaries (`acquire_booking_hold`, `quote_my_booking_checkout`, `22023`/`23514`).
6. No overlapping non-cancelled/non-rejected bookings on the same room (`bookings_room_booking_period_excl` GiST constraint, `SLOT_OVERLAP_CONFLICT`).
7. Hold TTL is clamped to 3–30 minutes; expired holds fail checkout (`acquire_booking_hold`, `BOOKING_HOLD_EXPIRED`, `55000`).
8. If server price changes between quote and commit, checkout fails with `CHECKOUT_PRICE_CHANGED` (`P0409` + `{old_price, new_price}`).
9. Immediate bookings require an open shift; future bookings without an open shift require `allow_future_bookings` + `allow_request_without_shift` (`acquire_booking_hold`, `55000`).
10. Pending transfers with an uploaded `receipt_url` are NEVER auto-cancelled; they enter `needs_manual_review = true` (`playspot-cancel-expired-pending-transfers`).
11. Customer cancellation (`cancel_my_booking`) is allowed only on own bookings in `pending` or `upcoming` (`42501`/`55000`).
12. Cash sessions can start unpaid; non-cash fixed bookings require payment before starting (`start_booking_session`, `PAYMENT_REQUIRED_BEFORE_SESSION_START`, `55000`).
13. Open-time sessions cannot be extended (`quote_booking_extension` / `request_booking_extension`, `OPEN_TIME_HAS_NO_EXTENSION`, `22023`).
14. Fixed-session extensions must be 1–720 min, total session `<= 1440` min, with no next-booking overlap (`BOOKING_EXTENSION_CONFLICT`, `23P01`).
15. Approving an extension does NOT collect money (`shift_payment_recorded: false`) and downgrades `'paid'` → `'partial'` (`approve_booking_extension`).
16. Canteen orders require 1–50 items, qty 1–100, sufficient stock (`OUT_OF_STOCK`), and booking in `pending`/`upcoming`/`in_progress` (`place_canteen_order`).
17. Overdue `in_progress` sessions are never auto-closed; shifts cannot close while any `in_progress` session is open (`OPEN_SESSIONS_MUST_CLOSE_FIRST`, `55000`).
18. Refunds cannot exceed available un-refunded collection or touch movements locked by an active payout (`initiate_booking_refund`, `55000`/`22023`).
19. Manual booking rejection is refused if any money has been collected or `deposit_paid = true` (`reject_manual_booking`, `55000`).
20. Loyalty booking points are awarded ONLY when `status = 'completed' AND payment_status = 'paid'` (`trg_booking_completed_loyalty`).
21. Referral claim requires a confirmed email (`claim_referral_code`, `confirm_email_first`), awards 100 pts referrer / 50 pts referred, once per account (`already_claimed`).
22. Tournament registration requires `status = 'registration_open'` and prevents duplicates (`register_for_tournament`, `23505`).
23. Tournament match submitter cannot self-confirm or self-dispute their own submission (`confirm_match_result` / `dispute_match_result`, `42501`).
24. Banned users are blocked from quoting/creating checkouts (`ACTIVE_ACCOUNT_REQUIRED`, `42501`).
25. Cashiers without `shifts_view_blind_cash` must use `blind_close_shift` and cannot read shift financial columns (`42501`).

---

## 5. UI VERSUS TRUTH (Every Disagreement Found — 46 Total)

Severity: **CRITICAL** (lies about money or breaks a paid flow), **HIGH** (wrong state, broken action, or hidden live data), **MEDIUM** (misleading copy, dead control, or partial fidelity), **LOW** (minor/colloquial).

### Money, Booking & Checkout Disagreements (CRITICAL / HIGH)
1. **Booking — Fake "Open Time" chip (`lib/features/booking/presentation/widgets/duration_selector.dart:37-39,83-88`):** UI lets user tap "Open time", but it calls `setDurationMinutes(maxDuration)` (up to 12 hours fixed) and charges upfront instead of creating an open-time session. — **CRITICAL**
2. **Checkout — Deposit shown as fake discount (`lib/features/checkout/presentation/widgets/vodafone_cash_bottom_sheet.dart:394-395,433-441`):** Compares `quote['original_total']` against `serverTransferAmount` (deposit), crossing out the full booking price next to the deposit as if it were a massive discount. — **CRITICAL**
3. **Checkout — Canteen addons & extra controllers missing from summary (`checkout_summary_card.dart:49-128`, `booking_review_summary.dart:43-73`):** Only shows `original_rooms_total`, discounts, and `final_total`; when addons or extra controllers exist, the displayed lines do not sum to `final_total`. — **CRITICAL**
4. **Checkout — Post-pay + Transfer skips transfer sheet (`checkout_bottom_pay_bar.dart:73-76,185-194`):** When `serverPaymentAfterPlayAllowed && !serverDepositRequired` and user picked Vodafone Cash/InstaPay, UI submits `manual_transfer` with `null` wallet phone → backend rejects (`22023`). — **CRITICAL**
5. **Tournaments — Paid registration is a silent no-op (`tournament_details_sticky_bar.dart:232-240`, `tournament_details_cubit.dart:170-172`):** Tapping Register on a paid tournament opens payment sheet without calling `registerForTournament()`, so `submitPayment` hits `if (userParticipant == null) return;` and does nothing. — **CRITICAL**
6. **Active Session — 90-min extension labeled "30 min" & unquoted (`extension_bottom_sheet.dart:31,226-233`, `active_session_cubit.dart:278`):** `_durations = [30, 60, 90]`, but `_durationLabel` defaults `90` to `AppStrings.min30` ("30 دقيقة") and `ActiveSessionCubit` only pre-quotes `[15, 30, 60]`. — **CRITICAL**
7. **Booking — Multi-room & activity bookings skip server quote RPC (`booking_cubit.dart:152-156`, `booking_state.dart:145-165`):** Falls back to client-side math (ignoring dynamic `pricing_rules` and putting total subtotal into hourly rate fields). — **HIGH**
8. **Checkout — Copy lies about card payments (`checkout_body.dart:88,138,160`, `ar.json:979`):** Promises "card details are never stored" when no card payment method exists in app or backend. — **HIGH**
9. **Checkout — Phantom Tax row (`checkout_summary_card.dart:58,109-117,207-214`):** Reads `tax_total`/`vat_total` that the backend never computes (0% tax). — **MEDIUM**
10. **Booking — "Price held for 10 minutes" shown before hold exists (`booking_bottom_bar.dart:152`):** Hold isn't created until tapping Continue, and price is not locked against `CHECKOUT_PRICE_CHANGED`. — **HIGH**
11. **Booking — Duration-limit reason prints wrong number (`duration_selector.dart:106-114`):** Prints currently selected `durationMinutes` instead of `maxDuration`. — **HIGH**
12. **Booking — "Editable" summary badge is non-tappable & hides extra rooms (`booking_session_summary.dart:28,66-72`).** — **MEDIUM**
13. **Lounge Details — Fixed promo treated as percentage (`lounge_promotion_decoder.dart:34-40`):** Reads `discount_value` without checking `discount_type`, turning EGP fixed discounts into `% OFF`. — **HIGH**
14. **Lounge Details — Single/Multi toggle ignores price for standard/VIP rooms (`room_model.dart:156-158`, `room_details_view.dart:63-65`, `room_details_dialog.dart:99-101`):** Toggle is shown whenever `hourlyRateMulti != hourlyRateSingle`, but `calculateEffectiveRate` only applies `hourlyRateMulti` if `isOpenArea`. — **HIGH**
15. **Lounge Details — `RoomModel.toJson()` strips all promo fields (`room_model.dart:214-241`):** Caching or route serialization via `MyExtraCodec` silently erases room promotions. — **HIGH**
16. **Lounge Details — Footer ignores selected rooms' price (`lounge_details_bottom_bar.dart:57-73`):** Always displays `Starts at {lounge.pricePerHour}` even after selecting rooms/controllers. — **MEDIUM**

### Live Sessions, My Bookings & Rejection Flow Disagreements (HIGH)
17. **My Bookings — `in_progress` (LIVE) bookings shown in "Past" tab as "Completed" with "Rebook" (`my_bookings_cubit.dart:65-71`, `booking_card.dart:229`, `booking_card_actions.dart:41-71`).** — **CRITICAL**
18. **My Bookings — Hidden partial-payment balance & transfer expiry (`booking_model.dart:41-44`, `booking_card.dart:73-80,248-251`):** Shows "Partially Paid" pill with no paid/due amounts; decodes `holdExpiresAt` but never renders transfer expiry countdown; runs a pointless 30s `setState` timer. — **HIGH**
19. **My Bookings — Rounded totals drop decimals (`booking_card_notice_callout.dart:24`, `booking_receipt_dialog.dart:520`):** Uses `.toStringAsFixed(0)`. — **MEDIUM**
20. **My Bookings — Hardcoded "20 minutes" late arrival contradicts `lounge.cashGracePeriodMinutes` (`booking_card_notice_callout.dart:22` vs `checkout_late_arrival_banner.dart:25-27`).** — **MEDIUM**
21. **Checkout — Rejected dialog buttons & timestamps lie (`booking_rejected_dialog.dart:26,145-182`, `checkout_screen.dart:108-118`):** "Upload New Proof" actually starts a brand-new hold/booking; "Back to My Bookings" calls `context.pop()` back to Booking; `reviewedAtLabel`/`proofTimestampLabel`/`submittedLabel` are never supplied. — **HIGH**
22. **Checkout — Hold-expired error says "10 minutes" even after 30-min transfer extension (`checkout_cubit.dart:22,260`).** — **MEDIUM**
23. **Active Session — Duplicate toasts & dialogs on every Realtime update (`active_session_screen.dart:51-58,126-157`):** Action statuses never reset to `initial` after `success`. — **HIGH**
24. **Active Session — Cancelled session shown as "Completed" with "Rate Experience" (`active_session_cubit.dart:397-424`, `session_summary_card.dart:92,126`).** — **HIGH**
25. **Active Session — Wrong empty-state title (`active_session_body.dart:90`):** Uses `noUpcomingBookings` instead of an active-session empty string. — **LOW**

### Tournaments Disagreements (HIGH)
26. **Tournaments — Match screen assumes every viewer is Player 1 & exposes controls to spectators (`tournament_match_screen.dart:193-195,229-243,266-310`):** Player 2 tapping "I Won" increments Player 1's score; spectators see Submit/Confirm/Dispute; submitter sees Confirm/Dispute (which backend refuses with `42501`); countdown auto-confirms for any viewer; "Checked In" pill is hardcoded whenever `stationNumber != null`. — **CRITICAL**
27. **Tournaments — Missing sticky-bar states (`tournament_details_sticky_bar.dart:46-249`):** `pendingPayment` + `unpaid`, `confirmed` pre-check-in, and `waitlist` all render no CTA/withdraw bar. — **HIGH**
28. **Tournaments — Payment sheet validates & discards `senderAccount` and `transactionReference`, and fetches PlaySpot support wallet instead of lounge wallet (`tournament_details_payment_sheet.dart:147,215-249,281-303`).** — **HIGH**
29. **Tournaments — Dispute proof image is attached in UI then silently discarded (`tournament_match_screen.dart:80-89`, `tournament_match_cubit.dart:166-198`).** — **HIGH**
30. **Tournaments — Withdraw offered after check-in (`tournament_details_sticky_bar.dart:124-142`) & `completed` filter hardcoded to `[]` (`tournaments_remote_data_source.dart:117-119`).** — **MEDIUM**

### Auth, App Status & Discovery Disagreements (HIGH / MEDIUM)
31. **Auth — Sign-in never reads `profiles` row (`email_auth_strategy.dart:40`, `google_auth_strategy.dart:143`, `supabase_oauth_flow.dart:190`):** Hardcodes `isBanned = false` and ignores `profiles.phone` — banned users bypass ban redirect until profile loads, and email-signed-up users on a new device get trapped on `/complete-profile`. — **HIGH**
32. **Auth — Forgot-password error kicks user back to email step (`forgot_password_bottom_sheet.dart:127-230`) + hardcoded English error (`forgot_password_cubit.dart:76`).** — **HIGH**
33. **Auth — Fake "Remember me" checkbox (`signin_form.dart:25,61-74`):** Local bool never wired to auth persistence. — **MEDIUM**
34. **Auth — `OTPVerificationScreen` wrong success toast & unawaited resend (`otp_verification_screen.dart:77,150-156`).** — **MEDIUM**
35. **App Status — `AppStatusRuntimeGuard` is dead code (never mounted) & `evaluateRedirect` skips maintenance when `user == null` (`app_router.dart:220-282`) & `MaintenanceScreen` renders dead support button when number is empty (`maintenance_screen.dart:141-151`).** — **HIGH**
36. **Lounge Details — Fake `playersCount` stepper (`room_players_card.dart:33-40,76-81`):** Local state never sent to cubit or backend. — **MEDIUM**
37. **Lounge Details — Booked `nextSlot` shows booked slot's START time instead of next free time (`room_details_view.dart:60-62`, `lounge_rooms_section.dart:155-158`).** — **HIGH**
38. **Lounge Details — Raw DB slug (`vip_room`) in room card subtitle (`lounge_rooms_section.dart:159-165`) & deep-link `RoomDetailsScreen._selectRoom` drops selected room/config (`room_details_screen.dart:86-93`).** — **MEDIUM**
39. **Home — Fetched `promotions` and `tournaments` never rendered (`home_screen.dart:203-385`); pagination load-more shimmer never triggers (`home_screen.dart:363`); broken offline cache fallback in `HomeRepositoryImpl` and `LoungeDetailsRepositoryImpl`.** — **MEDIUM**
40. **Search — City/activity/distance filters run client-side on 100-row fetch; unlocalized English activity names; wrong empty-state button (`clearTournamentFilters`); `All` pill ignores sheet filters (`search_screen.dart:106-122,181-190,352,473`).** — **MEDIUM**
41. **Favorites — Missing `distance_km` and `promotions` on cards (`favorites_remote_data_source.dart:28-31`); skeleton flash on unfavorite (`favorites_cubit.dart:86-88`).** — **LOW**

### Profile, Loyalty & Notifications Disagreements (HIGH / MEDIUM)
42. **Profile — Redeem Points dialog shows stale/empty voucher code (`redeem_points_screen.dart:39-49`, `profile_cubit.dart:283-297`):** Emits `redeemSuccess` before `myVouchers` refreshes. — **HIGH**
43. **Profile — Dead "Payment Methods" row (`notification_settings_screen.dart:107-117`) & swallowed save failures (`profile_remote_data_source.dart:519-524`) despite "Settings saved to your account" copy.** — **HIGH**
44. **Profile — Conflicting loyalty tier fallbacks (`profile_remote_data_source.dart:563` vs `profile_cubit.dart:141`), unbacked "under 24h" SLA copy (`help_support_screen.dart:264`), raw localization key sent as `p_issue_type` (`help_support_screen.dart:120`), hardcoded Arabic location errors (`profile_remote_data_source.dart:278-299`).** — **MEDIUM**
45. **Notifications — Tap handler bypasses `NotificationRouter` and dumps 5 types onto `MyBookings` (`notifications_screen.dart:68-139`); UTC dates formatted without `.toLocal()` (`notification_item.dart:118`); regex scrapes random uppercase strings as promo codes (`notifications_screen.dart:178-186`).** — **HIGH**
46. **Copy (App-Wide) — Egyptian colloquial Arabic across `assets/lang/ar.json`:** 40+ keys (e.g., `L6`, `L212`, `L214`, `L283`, `L798-806`, `L852-872`, `L927-1056`) violate the Modern Standard Arabic (فصحى) rule. Plus `vodafone_cash_bottom_sheet.dart:287` sends hardcoded Arabic WhatsApp text in English locale. — **MEDIUM**

**Backend notes (documented only, not modified):** `[BACKEND DEFECT]` `bookings.payment_status` is written as `'partial'` by RPCs while the `payment_status` enum defines `'partially_paid'`; `get_notifications_page` does not accept/use the `lang` param Dart passes to its wrapper; `dispute_match_result` has no `p_proof_image_url` parameter.

---

## 6. THE FIX ORDER (Smallest & Highest-Risk First)

### Block T1 — Checkout & Booking Money Truth (CRITICAL)
- **Files:** `lib/features/booking/presentation/widgets/duration_selector.dart`, `booking_bottom_bar.dart`, `lib/features/checkout/presentation/widgets/checkout_summary_card.dart`, `booking_review_summary.dart`, `vodafone_cash_bottom_sheet.dart`, `checkout_bottom_pay_bar.dart`, `checkout_body.dart`, `booking_rejected_dialog.dart`, `checkout_screen.dart`.
- **Changes:**
  1. Remove or disable the fake "Open Time" chip in `duration_selector.dart` until customer open-time RPC exists; fix `_limitReason` to format `maxDuration` instead of `state.durationMinutes`.
  2. Add `extras_total` / canteen addons & extra-controller lines to `CheckoutSummaryCard` and `BookingReviewSummary` so displayed rows sum to `final_total`; remove phantom tax lookup.
  3. Fix `VodafoneCashBottomSheet._originalQuoteAmount()` to only strike through when `widget.amount` is a discounted full total — never cross out `original_total` against a `reservation_deposit`.
  4. Fix `checkout_bottom_pay_bar.dart` so `vodafoneCash`/`instaPay` ALWAYS open the transfer sheet even when `serverPaymentAfterPlayAllowed` is true.
  5. Replace "card details never stored" copy; align `BookingRejectedDialog` button labels/actions with real behavior (`Back to My Bookings` -> `context.goNamed(RouterKeys.myBookings)`, retry copy -> "Book again").
- **Done when:** Unit/widget tests assert (a) summary line items sum to `final_total` with addons, (b) deposit transfer sheet never renders strikethrough `original_total`, (c) `manual_transfer` never submits with null `sender_wallet_phone`, (d) zero "card" copy in checkout.

### Block T2 — Active Session & My Bookings Live-State Truth (CRITICAL)
- **Files:** `lib/features/active_session/presentation/widgets/extension_bottom_sheet.dart`, `active_session_cubit.dart`, `active_session_screen.dart`, `lib/features/my_bookings/presentation/my_bookings_cubit.dart`, `widgets/booking_card.dart`, `widgets/booking_card_actions.dart`, `widgets/booking_card_notice_callout.dart`.
- **Changes:**
  1. Sync `ExtensionBottomSheet._durations` with `ActiveSessionCubit` (`[15, 30, 60]`, or add `90` label + server quote) so every option has an accurate label and server quote.
  2. Reset `extendStatus`/`orderStatus`/`staffRequestStatus` to `initial` after handling so Realtime updates never replay old toasts/dialogs; stop showing cancelled sessions as "Completed" / "Rate Experience".
  3. Move `BookingStatus.inProgress` out of `pastBookings` into `upcomingBookings` (or dedicated live banner/card) with `"Active / Live"` pill and `"Open Live Session"` CTA instead of `"Completed"` + `"Rebook"`.
  4. Show `holdExpiresAt` countdown on pending transfer cards (removing empty 30s timer), show paid/due breakdown on `partial` bookings, use `lounge.cashGracePeriodMinutes` instead of hardcoded `20`, and preserve decimals on non-integer prices.
- **Done when:** Widget tests verify 30/60/90 labels & quotes, `in_progress` booking renders Live CTA (not Rebook), and Realtime emission does not replay previous order toasts.

### Block T3 — Tournaments Paid Registration & Match Integrity (CRITICAL)
- **Files:** `lib/features/tournaments/presentation/widgets/tournament_details_sticky_bar.dart`, `tournament_details_payment_sheet.dart`, `live_match/tournament_match_screen.dart`, `tournament_match_cubit.dart`, `tournament_match_dispute_sheet.dart`.
- **Changes:**
  1. For paid tournaments (`participant == null && entryFee > 0`), call `registerForTournament()` first, then open `TournamentDetailsPaymentSheet` once `userParticipant` exists; add missing sticky-bar states for `pendingPayment/unpaid`, `confirmed`, and `waitlist`, and hide Withdraw once `checkedIn == true`.
  2. Remove unpersisted `senderAccount`/`transactionReference` fields from tournament payment sheet (or wire to RPC) and read the lounge's wallet info instead of PlaySpot support wallet.
  3. In `TournamentMatchScreen`, check `currentUserId` against `player1Id` / `player2Id`: hide submit/confirm/dispute from spectators, map "I Won" to the viewer's own side, hide Confirm/Dispute from the result submitter, stop auto-confirming for non-opponents, remove hardcoded "Checked In" pill, and remove unused proof picker from dispute sheet until RPC supports it.
- **Done when:** Tests verify paid registration calls `register_for_tournament` before `submit_tournament_payment`, Player 2 "I Won" increments `scorePlayer2`, and spectators/submitters cannot see forbidden match controls.

### Block T4 — Auth, App Status & Notifications Correctness (HIGH)
- **Files:** `lib/features/auth/data/strategies/*`, `forgot_password_bottom_sheet.dart`, `forgot_password_cubit.dart`, `signin_form.dart`, `otp_verification_screen.dart`, `lib/features/app_status/presentation/widgets/app_status_runtime_guard.dart`, `maintenance_screen.dart`, `lib/art_core/router/app_router.dart`, `lib/features/notifications/presentation/notifications_screen.dart`, `notification_item.dart`, `lib/features/profile/presentation/profile/redeem_points_screen.dart`, `profile_cubit.dart`, `notification_settings_screen.dart`, `profile_remote_data_source.dart`.
- **Changes:**
  1. Fetch `profiles` (`is_banned`, `banned_reason`, `phone`) on sign-in so ban & phone guards have truth.
  2. Track `ForgotPasswordStep` independently of `ForgotPasswordStatus.failure` so failed OTP/reset stays on the current step; localize `"Passwords don't match"`; remove fake `Remember me` checkbox; fix OTP resend await/toast.
  3. Mount `AppStatusRuntimeGuard` at app root; enforce maintenance check in `evaluateRedirect` even when `user == null`; hide empty support button on `MaintenanceScreen`; localize `MaintenanceBanner`.
  4. Return the newly created voucher code directly from `redeem_points` into `ProfileState` so `RedeemPointsScreen` never reads stale `myVouchers.last`; rethrow notification-settings save failures; remove dead "Payment Methods" row.
  5. Delegate `NotificationsScreen._handleNotificationTap` to `NotificationRouter`, format `createdAt.toLocal()`, and remove regex promo scraping.
- **Done when:** Unit/widget tests verify banned user redirect on sign-in, forgot-password stays on OTP step on error, redeem dialog displays the returned voucher code, and all notification types route cleanly.

### Block T5 — Discovery, Lounge Details & Room Parity Cleanup (MEDIUM)
- **Files:** `lib/features/lounge_details/data/models/room_model.dart`, `lounge_details_repository_impl.dart`, `widgets/room_players_card.dart`, `widgets/lounge_rooms_section.dart`, `widgets/room_details_view.dart`, `lounge_details_screen.dart`, `lib/features/home/data/repositories/home_repository_impl.dart`, `lounge_promotion_decoder.dart`, `home_screen.dart`, `lib/features/search/presentation/search_screen.dart`.
- **Changes:**
  1. Remove fake `playersCount` stepper from `RoomPlayersCard` (show read-only capacity until backend supports per-player count); fix booked `nextSlot` calculation to show the end of the blocking slot (next free time); use `room.spaceTypeLabel(isArabic)` instead of raw DB slug.
  2. Fix `RoomModel.toJson()` to serialize promo fields; fix `RoomModel.calculateEffectiveRate` so Single/Multi toggle matches displayed price; fix `LoungePromotionDecoder` to respect `discount_type`.
  3. Fix `result.fold` cache fallback bug in `HomeRepositoryImpl` and `LoungeDetailsRepositoryImpl`; fix Home `loadingMore` shimmer predicate; wire `SearchScreen` city/activity/radius params to `discover_lounges` and replace `clearTournamentFilters`.
- **Done when:** Unit tests verify `RoomModel` promo round-trip, offline cache fallback returns `Right(cached)`, fixed-EGP promos never render as `%`, and `RoomPlayersCard` has no dead stepper.

### Block T6 — Modern Standard Arabic (فصحى) Copy Sweep (MEDIUM)
- **Files:** `assets/lang/ar.json`, `lib/features/checkout/presentation/widgets/vodafone_cash_bottom_sheet.dart`, `lib/features/active_session/data/datasources/remote/active_session_remote_data_source.dart`, `lib/features/profile/data/datasources/remote/profile_remote_data_source.dart`.
- **Changes:**
  1. Convert all 40+ Egyptian colloquial strings in `assets/lang/ar.json` (lines 6, 212–214, 283, 798–806, 852–872, 927–1056) to crisp Modern Standard Arabic (فصحى).
  2. Move hardcoded Arabic error/WhatsApp strings out of Dart files into `AppStrings` + `en.json`/`ar.json`.
- **Done when:** Automated grep over `assets/lang/ar.json` finds zero colloquial markers (`مش `, `عايز`, `عشان`, `دلوقتي`, `مفيش`, `لسه`, `تاني`, `اتعمل`, `قربت`, `دقايق`, `الفلوس`, `بس`) and key parity between `en.json` and `ar.json` is 100%.
