-- Full 19-step booking lifecycle, negative paths, and Cash Trust verification
-- against dedicated playspot-review-20261215 synthetic fixture (transactional rollback).
\set ON_ERROR_STOP on
BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM private.local_development_environment WHERE environment='synthetic-only-v1') THEN
    RAISE EXCEPTION 'Synthetic review stack required';
  END IF;
END $$;

\ir ../../migrations/20261229150000_reconcile_booking_tender_contract.sql
\ir ../../migrations/20261229153000_restore_live_booking_contract.sql
\ir ../../migrations/20261229170000_canteen_order_lifecycle.sql

DO $$
DECLARE
  v_lounge uuid := '0d67a040-798d-4248-a7c8-61b4f1243c39';
  v_cashier uuid := 'b4cf216a-30a1-4a5e-8783-e1a1891e6463';
  v_owner uuid := 'd2f7e492-ad9c-4ebb-883d-37afdfde2e45';
  v_shift uuid := 'c6583852-8544-46a6-ae35-1f609d6012c5';
  v_room1 uuid := '951b65db-af47-4a5e-a00c-11ed34659fb8'; -- PC 10
  v_room2 uuid := 'da76ead1-e087-45d7-8cfe-6a3561d7097f'; -- PC 12
  v_cola uuid := 'e2bc84ba-8fc8-43c7-afd6-f25ed914aeea';
  v_coffee uuid := '52d1ee24-7b6b-4b9d-bd5b-9bcb6254d222';
  v_player uuid;
  v_hold_res jsonb;
  v_hold_token uuid;
  v_quote jsonb;
  v_checkout jsonb;
  v_b1 uuid;
  v_b2 uuid;
  v_rooms_req jsonb;
  v_extras_req jsonb;
  v_cola_start int;
  v_coffee_start int;
  v_cola_now int;
  v_coffee_now int;
  v_op1 uuid := gen_random_uuid();
  v_op2 uuid := gen_random_uuid();
  v_op_cash1 uuid := gen_random_uuid();
  v_op_cash2 uuid := gen_random_uuid();
  v_dep_res jsonb;
  v_cash_res jsonb;
  v_end_res jsonb;
  v_fin jsonb;
  v_cnt int;
  v_elig jsonb;
  v_future_start timestamp := ((now() AT TIME ZONE 'Africa/Cairo')::date + 2 + time '18:00:00');
  v_future_end timestamp := ((now() AT TIME ZONE 'Africa/Cairo')::date + 2 + time '19:00:00');
  v_b_cancel uuid;
  v_credit_booking uuid;
  v_due bigint;
  v_closed_order uuid;
  v_credit_op uuid := gen_random_uuid();
  v_unmatched public.bookings%ROWTYPE;
  v_b_noshow uuid;
  v_b_noshow2 uuid;
  v_cancel_res jsonb;
  v_hold_expired uuid;
  v_review_res jsonb;
BEGIN
  -- Create an isolated fresh synthetic customer inside this rolled-back transaction
  v_player := gen_random_uuid();
  INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at)
  VALUES (v_player, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
          'qa-e2e-player@kazmo.invalid', 'x', now(), now(), now());
  INSERT INTO public.profiles (id, email, full_name, phone, role, is_active)
  VALUES (v_player, 'qa-e2e-player@kazmo.invalid', 'QA Lifecycle Player', '01098765432', 'user', true)
  ON CONFLICT (id) DO UPDATE SET full_name = EXCLUDED.full_name, phone = EXCLUDED.phone, is_active = true;

  -- Ensure lounge allows cash in trust mode (default policy) and target rooms are free inside this rolled-back tx
  UPDATE public.lounges
  SET allow_cash_payment = true, require_prepaid_first_time = false, no_show_grace_minutes = 15
  WHERE id = v_lounge;
  UPDATE public.bookings SET status = 'completed' WHERE room_id IN (v_room1, v_room2) AND status = 'in_progress';
  UPDATE public.rooms SET status = 'available', is_available = true WHERE id IN (v_room1, v_room2);

  -- Snapshot initial stock
  SELECT stock_quantity INTO STRICT v_cola_start FROM public.extras WHERE id = v_cola;
  SELECT stock_quantity INTO STRICT v_coffee_start FROM public.extras WHERE id = v_coffee;

  -- === STEP 1: Browse lounge rooms as authenticated player ===
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_player::text, true);

  SELECT count(*) INTO v_cnt FROM public.rooms WHERE lounge_id = v_lounge AND id IN (v_room1, v_room2);
  IF v_cnt <> 2 THEN
    RAISE EXCEPTION 'Step 1 failed: expected 2 target rooms, got %', v_cnt;
  END IF;

  -- === STEPS 2-4: Select 2 rooms, independent extras, acquire hold, quote ===
  v_hold_res := public.acquire_booking_hold(ARRAY[v_room1, v_room2], v_future_start, v_future_end, 10);
  v_hold_token := (v_hold_res->>'hold_token')::uuid;
  IF v_hold_token IS NULL THEN
    RAISE EXCEPTION 'Step 5 failed: acquire_booking_hold returned no token';
  END IF;

  v_rooms_req := jsonb_build_array(
    jsonb_build_object('room_id', v_room1, 'play_mode', 'single', 'extra_controllers', 0),
    jsonb_build_object('room_id', v_room2, 'play_mode', 'single', 'extra_controllers', 0)
  );
  v_extras_req := jsonb_build_array(
    jsonb_build_object('extra_id', v_cola, 'quantity', 2, 'room_id', v_room1),
    jsonb_build_object('extra_id', v_coffee, 'quantity', 1, 'room_id', v_room2)
  );

  v_quote := public.quote_my_booking_checkout(v_hold_token, v_rooms_req, v_extras_req, NULL);
  -- Multi-room cash rule check (6D): 2 rooms must block cash
  IF (v_quote->>'cash_available')::boolean IS NOT FALSE
     OR v_quote->>'cash_block_reason' IS DISTINCT FROM 'CASH_MULTI_ROOM_REQUIRES_DEPOSIT' THEN
    RAISE EXCEPTION '6D Multi-room cash check failed: %', v_quote;
  END IF;

  -- Server must reject cash for multi-room checkout
  BEGIN
    PERFORM public.create_my_booking_checkout(v_hold_token, v_rooms_req, v_extras_req, NULL, 'cash', NULL, NULL, NULL);
    RAISE EXCEPTION '6D Multi-room cash checkout should have been rejected';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    IF SQLERRM IS DISTINCT FROM 'CASH_MULTI_ROOM_REQUIRES_DEPOSIT' THEN RAISE; END IF;
  END;

  -- === STEP 8: Submit manual_transfer with synthetic receipt proof ===
  v_checkout := public.create_my_booking_checkout(
    v_hold_token, v_rooms_req, v_extras_req, NULL,
    'manual_transfer', '01098765432', 'payment-proofs/qa/synthetic-proof.png', 'REF-E2E-001'
  );
  v_b1 := (v_checkout->'booking_ids'->>0)::uuid;
  v_b2 := (v_checkout->'booking_ids'->>1)::uuid;
  IF v_b1 IS NULL OR v_b2 IS NULL OR v_b1 = v_b2 THEN
    RAISE EXCEPTION 'Step 8 failed: expected 2 distinct booking IDs, got %', v_checkout;
  END IF;

  -- Verify uploaded proof != collected funds (0 movements, unpaid) & stock reserved once
  RESET ROLE;
  SELECT stock_quantity INTO STRICT v_cola_now FROM public.extras WHERE id = v_cola;
  SELECT stock_quantity INTO STRICT v_coffee_now FROM public.extras WHERE id = v_coffee;
  IF v_cola_now <> v_cola_start - 2 OR v_coffee_now <> v_coffee_start - 1 THEN
    RAISE EXCEPTION 'Stock reservation mismatch after checkout';
  END IF;
  SELECT count(*) INTO v_cnt FROM private.booking_money_movements WHERE booking_id IN (v_b1, v_b2);
  IF v_cnt <> 0 THEN
    RAISE EXCEPTION 'Uploaded transfer proof must NOT create collected money movements';
  END IF;
  IF EXISTS (SELECT 1 FROM public.bookings WHERE id IN (v_b1, v_b2) AND payment_status <> 'unpaid') THEN
    RAISE EXCEPTION 'Pending booking with proof must remain unpaid until verified';
  END IF;

  -- === STEP 9: Cashier verifies pending bookings & confirms ZERO premature canteen alerts ===
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);

  IF EXISTS (
    SELECT 1 FROM public.get_active_lounge_requests_page(v_lounge, 1, 50)
    WHERE (data->>'booking_id')::uuid IN (v_b1, v_b2)
  ) THEN
    RAISE EXCEPTION 'Pending bookings triggered premature canteen alerts!';
  END IF;

  -- === STEP 10: Cashier approves synthetic deposit for BOTH bookings + idempotency ===
  v_dep_res := public.verify_booking_deposit_transfer(v_b1, v_shift, v_op1, 'REF-E2E-001-R1', 'lounge');
  IF (v_dep_res->>'replayed')::boolean IS NOT FALSE OR (v_dep_res->>'collected_minor')::bigint <= 0 THEN
    RAISE EXCEPTION 'Step 10 deposit1 failed: %', v_dep_res;
  END IF;
  -- Replay same operation_id must be idempotent
  v_dep_res := public.verify_booking_deposit_transfer(v_b1, v_shift, v_op1, 'REF-E2E-001-R1', 'lounge');
  IF (v_dep_res->>'replayed')::boolean IS NOT TRUE THEN
    RAISE EXCEPTION 'Step 10 deposit replay was not idempotent';
  END IF;
  -- Replay with changed payload must fail closed
  BEGIN
    PERFORM public.verify_booking_deposit_transfer(v_b1, v_shift, v_op1, 'CHANGED-REF', 'lounge');
    RAISE EXCEPTION 'Changed deposit replay payload accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN
    IF SQLERRM IS DISTINCT FROM 'DEPOSIT_VERIFICATION_REPLAY_CONFLICT' THEN RAISE; END IF;
  END;

  v_dep_res := public.verify_booking_deposit_transfer(v_b2, v_shift, v_op2, 'REF-E2E-001-R2', 'lounge');
  IF (v_dep_res->>'replayed')::boolean IS NOT FALSE OR (v_dep_res->>'collected_minor')::bigint <= 0 THEN
    RAISE EXCEPTION 'Step 10 deposit2 failed: %', v_dep_res;
  END IF;

  -- === STEP 12: Start each session independently ===
  -- Free rooms first in case prior fixture left them occupied
  RESET ROLE;
  UPDATE public.bookings SET status = 'completed' WHERE room_id IN (v_room1, v_room2) AND status = 'in_progress';
  UPDATE public.rooms SET status = 'available', is_available = true WHERE id IN (v_room1, v_room2);

  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);

  PERFORM public.start_booking_session(v_b1);
  PERFORM public.start_booking_session(v_b2);

  -- Now pre-ordered canteen orders MUST appear in live requests with real player name!
  SELECT count(*) INTO v_cnt
  FROM public.get_active_lounge_requests_page(v_lounge, 1, 50)
  WHERE (data->>'booking_id')::uuid IN (v_b1, v_b2)
    AND data->>'user_name' = 'QA Lifecycle Player';
  IF v_cnt <> 2 THEN
    RAISE EXCEPTION 'Step 12 expected 2 active canteen alerts with real player name, got %', v_cnt;
  END IF;

  -- === STEP 13: Add another identical product order during active session ===
  PERFORM public.place_canteen_order(
    v_b1,
    jsonb_build_array(jsonb_build_object('extra_id', v_cola, 'quantity', 2)),
    'Second round of Cola'
  );
  RESET ROLE;
  SELECT stock_quantity INTO STRICT v_cola_now FROM public.extras WHERE id = v_cola;
  IF v_cola_now <> v_cola_start - 4 THEN
    RAISE EXCEPTION 'Step 13 expected Cola stock %, got %', v_cola_start - 4, v_cola_now;
  END IF;
  SELECT count(*) INTO v_cnt FROM public.canteen_orders WHERE booking_id = v_b1;
  IF v_cnt <> 2 THEN
    RAISE EXCEPTION 'Step 13 expected 2 distinct canteen_orders on b1, got %', v_cnt;
  END IF;

  -- === STEP 14: Extend session b1 by 30 mins ===
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  PERFORM public.extend_booking_session(v_b1, 30, NULL);

  -- === STEP 15: End sessions (session completion != payment completion!) ===
  v_end_res := public.complete_booking_session(v_b1, v_cashier);
  IF v_end_res->>'status' <> 'completed' OR v_end_res->>'payment_status' <> 'partial' THEN
    RAISE EXCEPTION 'Step 15 b1 must complete as partial unpaid balance, got %', v_end_res;
  END IF;
  v_end_res := public.complete_booking_session(v_b2, v_cashier);
  IF v_end_res->>'status' <> 'completed' OR v_end_res->>'payment_status' <> 'partial' THEN
    RAISE EXCEPTION 'Step 15 b2 must complete as partial unpaid balance, got %', v_end_res;
  END IF;

  SELECT id INTO STRICT v_closed_order FROM public.canteen_orders WHERE booking_id=v_b2;
  BEGIN
    PERFORM public.resolve_live_request('canteen_order',v_closed_order);
    RAISE EXCEPTION 'Closed session accepted a preparation action';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'CANTEEN_ORDER_BOOKING_NOT_ACTIVE' THEN RAISE; END IF;
  END;

  -- === STEPS 16-17: Collect remaining balances atomically + verify ledger & replay ===
  v_cash_res := public.checkout_booking_cash_atomic(v_b1, v_shift, NULL, v_op_cash1, 0, 0, NULL);
  IF (v_cash_res->>'replayed')::boolean IS TRUE THEN
    RAISE EXCEPTION 'Step 16 b1 fresh cash checkout marked replayed';
  END IF;
  -- Replay same operation_id must return replayed=true
  v_cash_res := public.checkout_booking_cash_atomic(v_b1, v_shift, NULL, v_op_cash1, 0, 0, NULL);
  IF (v_cash_res->>'replayed')::boolean IS NOT TRUE THEN
    RAISE EXCEPTION 'Step 16 b1 replay was not idempotent';
  END IF;
  -- Overpayment after full settlement must be rejected
  BEGIN
    PERFORM public.checkout_booking_cash_atomic(v_b1, v_shift, 100, gen_random_uuid(), 0, 0, NULL);
    RAISE EXCEPTION 'Overpayment after settlement accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN
    IF SQLERRM IS DISTINCT FROM 'CASH_EXCEEDS_OUTSTANDING_BALANCE' THEN RAISE; END IF;
  END;

  PERFORM public.checkout_booking_cash_atomic(v_b2, v_shift, NULL, v_op_cash2, 0, 0, NULL);

  RESET ROLE;
  v_fin := private.booking_financial_amounts(v_b1);
  IF (v_fin->>'balance_due_minor')::bigint IS DISTINCT FROM 0 THEN
    RAISE EXCEPTION 'Step 17 b1 expected 0 balance due, got %', v_fin;
  END IF;
  v_fin := private.booking_financial_amounts(v_b2);
  IF (v_fin->>'balance_due_minor')::bigint IS DISTINCT FROM 0 THEN
    RAISE EXCEPTION 'Step 17 b2 expected 0 balance due, got %', v_fin;
  END IF;

  -- Player history and review are checked under the authenticated player role.
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_player::text, true);
  IF (SELECT count(*) FROM public.bookings
      WHERE id IN (v_b1, v_b2) AND user_id = v_player AND lounge_id = v_lounge
        AND status = 'completed' AND payment_status = 'paid') <> 2 THEN
    RAISE EXCEPTION 'Step 18 player history is missing a settled booking';
  END IF;

  -- === STEP 19: Customer submits review ===
  v_review_res := public.submit_lounge_review(v_lounge, v_b1, 5, 'Great isolated E2E session');

  IF (v_review_res->>'success')::boolean IS NOT TRUE OR NOT EXISTS (
    SELECT FROM public.lounge_reviews
    WHERE id = (v_review_res->>'review_id')::uuid AND booking_id = v_b1
      AND lounge_id = v_lounge AND user_id = v_player AND rating = 5
  ) THEN
    RAISE EXCEPTION 'Step 19 review missing or attached to wrong booking';
  END IF;

  -- === EDGE CASE 1: Expired hold rejected ===
  v_hold_res := public.acquire_booking_hold(ARRAY[v_room1], v_future_start + interval '2 days', v_future_end + interval '2 days', 10);
  v_hold_expired := (v_hold_res->>'hold_token')::uuid;
  RESET ROLE;
  UPDATE public.booking_holds SET expires_at = now() - interval '1 minute' WHERE hold_token = v_hold_expired;
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_player::text, true);
  BEGIN
    PERFORM public.create_my_booking_checkout(
      v_hold_expired,
      jsonb_build_array(jsonb_build_object('room_id', v_room1, 'play_mode', 'single', 'extra_controllers', 0)),
      '[]'::jsonb, NULL, 'cash', NULL, NULL, NULL
    );
    RAISE EXCEPTION 'Expired hold was accepted';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'BOOKING_HOLD_EXPIRED' THEN RAISE; END IF;
  END;

  -- === EDGE CASE 2: Player cancellation restores canteen stock & credits lounge wallet ===
  v_hold_res := public.acquire_booking_hold(ARRAY[v_room1], v_future_start + interval '3 days', v_future_end + interval '3 days', 10);
  v_hold_token := (v_hold_res->>'hold_token')::uuid;
  v_checkout := public.create_my_booking_checkout(
    v_hold_token,
    jsonb_build_array(jsonb_build_object('room_id', v_room1, 'play_mode', 'single', 'extra_controllers', 0)),
    jsonb_build_array(jsonb_build_object('extra_id', v_coffee, 'quantity', 1, 'room_id', v_room1)),
    NULL, 'manual_transfer', '01098765432', 'payment-proofs/qa/cancel-proof.png', 'REF-CANCEL-1'
  );
  v_b_cancel := (v_checkout->'booking_ids'->>0)::uuid;

  -- Cashier approves deposit first so cancellation refunds into lounge credit
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  PERFORM public.verify_booking_deposit_transfer(v_b_cancel, v_shift, gen_random_uuid(), 'REF-CANCEL-1', 'lounge');

  -- Player cancels taking lounge_credit -> stock restored + credit granted
  PERFORM set_config('request.jwt.claim.sub', v_player::text, true);
  v_cancel_res := public.cancel_my_booking(v_b_cancel, 'QA cancel test', 'lounge_credit');
  IF (v_cancel_res->>'success')::boolean IS NOT TRUE
     OR COALESCE((v_cancel_res->>'credit_balance_after')::numeric, 0) <= 0 THEN
    RAISE EXCEPTION 'Cancellation credit refund failed: %', v_cancel_res;
  END IF;
  RESET ROLE;
  SELECT stock_quantity INTO STRICT v_coffee_now FROM public.extras WHERE id = v_coffee;
  IF v_coffee_now <> v_coffee_start - 1 THEN
    RAISE EXCEPTION 'Cancellation did not restore Coffee stock cleanly: expected %, got %', v_coffee_start - 1, v_coffee_now;
  END IF;

  -- === EDGE CASE 3 & SECTION 6D: Cash Trust Business Rules ===
  -- Baseline: 0 strikes -> trusted & cash available for 1 room
  v_elig := private.evaluate_player_cash_eligibility(v_player, v_lounge, 1, NULL, false);
  IF (v_elig->>'cash_available')::boolean IS NOT TRUE OR v_elig->>'cash_trust_status' <> 'trusted' THEN
    RAISE EXCEPTION '6D baseline trusted check failed: %', v_elig;
  END IF;

  -- Early no-show before grace must be rejected
  INSERT INTO public.bookings (user_id, room_id, lounge_id, date, start_time, end_time, room_price, total_price, status, payment_status, payment_method)
  VALUES (v_player, v_room1, v_lounge, CURRENT_DATE + 5, time '15:00', time '16:00', 100, 100, 'upcoming', 'unpaid', 'cash')
  RETURNING id INTO v_b_noshow;

  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  BEGIN
    PERFORM public.record_booking_no_show(v_b_noshow, 'Too early');
    RAISE EXCEPTION 'Early no-show before grace period was accepted!';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'NO_SHOW_GRACE_NOT_ELAPSED' THEN RAISE; END IF;
  END;

  -- Clean up the future early-no-show test booking so no active cash booking blocks the 1st-strike check
  RESET ROLE;
  UPDATE public.bookings SET status = 'cancelled' WHERE id = v_b_noshow;

  -- Select two existing past-grace fixture bookings inside this rolled-back tx
  -- so enforce_minimum_booking_lead_time remains active and untouched.
  SELECT b.id INTO STRICT v_b_noshow
  FROM public.bookings b
  WHERE b.lounge_id = v_lounge
    AND b.status IN ('pending', 'upcoming')
    AND b.checked_in_at IS NULL
    AND b.actual_start_time IS NULL
    AND b.date < CURRENT_DATE
  ORDER BY b.created_at ASC
  LIMIT 1;

  SELECT b.id INTO STRICT v_b_noshow2
  FROM public.bookings b
  WHERE b.lounge_id = v_lounge
    AND b.status IN ('pending', 'upcoming')
    AND b.checked_in_at IS NULL
    AND b.actual_start_time IS NULL
    AND b.date < CURRENT_DATE
    AND b.id <> v_b_noshow
  ORDER BY b.created_at ASC
  LIMIT 1;

  UPDATE public.bookings SET user_id = v_player, status = 'upcoming' WHERE id = v_b_noshow;

  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  PERFORM public.record_booking_no_show(v_b_noshow, 'First no-show');

  RESET ROLE;
  v_elig := private.evaluate_player_cash_eligibility(v_player, v_lounge, 1, NULL, false);
  IF (v_elig->>'cash_available')::boolean IS NOT TRUE
     OR v_elig->>'cash_trust_status' <> 'warned'
     OR (v_elig->>'no_show_strikes_count')::int <> 1 THEN
    RAISE EXCEPTION '6D 1st no-show warning check failed: %', v_elig;
  END IF;

  -- 2nd no-show -> status = deposit_required, cash BLOCKED server-side
  UPDATE public.bookings SET user_id = v_player, status = 'upcoming' WHERE id = v_b_noshow2;
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  PERFORM public.record_booking_no_show(v_b_noshow2, 'Second no-show');

  RESET ROLE;
  v_elig := private.evaluate_player_cash_eligibility(v_player, v_lounge, 1, NULL, false);
  IF (v_elig->>'cash_available')::boolean IS NOT FALSE
     OR v_elig->>'cash_trust_status' <> 'deposit_required'
     OR v_elig->>'cash_block_reason' <> 'NO_SHOW_DEPOSIT_REQUIRED' THEN
    RAISE EXCEPTION '6D 2nd no-show deposit_required check failed: %', v_elig;
  END IF;

  -- Enforce mode must raise P0001
  BEGIN
    PERFORM private.evaluate_player_cash_eligibility(v_player, v_lounge, 1, NULL, true);
    RAISE EXCEPTION '6D enforce=true did not reject 2-strike player';
  EXCEPTION WHEN SQLSTATE 'P0001' THEN
    IF SQLERRM IS DISTINCT FROM 'NO_SHOW_DEPOSIT_REQUIRED' THEN RAISE; END IF;
  END;

  -- Strict lounge policy (require_prepaid_first_time = true): player has 2 completed bookings (< 3) -> blocked
  UPDATE public.lounges SET require_prepaid_first_time = true WHERE id = v_lounge;
  v_elig := private.evaluate_player_cash_eligibility(v_player, v_lounge, 1, NULL, false);
  IF (v_elig->>'cash_available')::boolean IS NOT FALSE
     OR v_elig->>'cash_block_reason' <> 'CASH_REQUIRES_COMPLETED_BOOKINGS' THEN
    RAISE EXCEPTION '6D strict lounge policy check failed: %', v_elig;
  END IF;

  -- Run after strike assertions so a second paid session date cannot reset trust.
  PERFORM set_config('request.jwt.claim.sub',v_player::text,true);
  -- Spend the cancellation credit, then settle a verified deposit plus cash.
  PERFORM set_config('role', 'authenticated', true);
  v_hold_res := public.acquire_booking_hold(ARRAY[v_room1], v_future_start + interval '4 days', v_future_end + interval '4 days', 10);
  v_checkout := public.create_my_booking_checkout(
    (v_hold_res->>'hold_token')::uuid,
    jsonb_build_array(jsonb_build_object('room_id',v_room1,'play_mode','single','extra_controllers',0)),
    '[]'::jsonb,NULL,'manual_transfer','01098765432','payment-proofs/qa/credit.png','REF-CREDIT-1');
  v_credit_booking := (v_checkout->'booking_ids'->>0)::uuid;
  PERFORM set_config('request.jwt.claim.sub',v_cashier::text,true);
  PERFORM public.verify_booking_deposit_transfer(v_credit_booking,v_shift,gen_random_uuid(),'REF-CREDIT-1','lounge');
  PERFORM public.start_booking_session(v_credit_booking);
  PERFORM public.complete_booking_session(v_credit_booking,v_cashier);
  RESET ROLE;
  SELECT round((total_price-credit_applied-deposit_amount)*100)::bigint INTO STRICT v_due
  FROM public.bookings WHERE id=v_credit_booking AND credit_applied>0 AND deposit_paid;
  IF v_due IS NULL OR v_due<=0 OR (private.booking_financial_amounts(v_credit_booking)->>'balance_due_minor')::bigint IS DISTINCT FROM v_due THEN
    RAISE EXCEPTION 'Incorrect due after credit and deposit';
  END IF;
  PERFORM set_config('role','authenticated',true);
  BEGIN
    PERFORM public.checkout_booking_cash_atomic(v_credit_booking,v_shift,v_due+1,gen_random_uuid(),0,0,NULL);
    RAISE EXCEPTION 'Accepted amount over net due';
  EXCEPTION WHEN SQLSTATE '22023' THEN
    IF SQLERRM IS DISTINCT FROM 'CASH_EXCEEDS_OUTSTANDING_BALANCE' THEN RAISE; END IF;
  END;
  -- One pound partial cash, repeated with the same operation, then auto-balance.
  v_cash_res := public.checkout_booking_cash_atomic(v_credit_booking,v_shift,100,v_credit_op,0,0,NULL);
  IF (v_cash_res->>'due_minor')::numeric IS DISTINCT FROM v_due-100 THEN
    RAISE EXCEPTION 'Partial collection ignored booking credit';
  END IF;
  v_cash_res := public.checkout_booking_cash_atomic(v_credit_booking,v_shift,100,v_credit_op,0,0,NULL);
  IF (v_cash_res->>'replayed')::boolean IS NOT TRUE THEN
    RAISE EXCEPTION 'Partial collection replay failed';
  END IF;
  v_due := v_due-100;
  v_cash_res := public.checkout_booking_cash_atomic(v_credit_booking,v_shift,NULL,gen_random_uuid(),0,0,NULL);
  RESET ROLE;
  IF (v_cash_res->>'collected_minor')::numeric IS DISTINCT FROM v_due
    OR (private.booking_financial_amounts(v_credit_booking)->>'balance_due_minor')::bigint IS DISTINCT FROM 0
    OR NOT EXISTS (SELECT FROM public.bookings WHERE id=v_credit_booking AND payment_status='paid') THEN
    RAISE EXCEPTION 'Incorrect credit settlement';
  END IF;

  SELECT * INTO STRICT v_unmatched FROM public.bookings WHERE id=v_credit_booking;
  v_unmatched.credit_applied := v_unmatched.credit_applied + 0.01;
  BEGIN
    PERFORM private.booking_tender_total(v_unmatched);
    RAISE EXCEPTION 'Unmatched credit accepted';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'BOOKING_CREDIT_NOT_RECONCILED' THEN RAISE; END IF;
  END;

  RAISE NOTICE 'ALL_19_STEPS_AND_CASH_TRUST_PASSED';
END $$;

ROLLBACK;
