-- Dedicated playspot-review-20261215 synthetic fixture only. Run with psql (transactional rollback).
\set ON_ERROR_STOP on
BEGIN;

DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM private.local_development_environment WHERE environment='synthetic-only-v1') THEN
    RAISE EXCEPTION 'Synthetic review stack required';
  END IF;
END $$;

\ir ../../migrations/20261229170000_canteen_order_lifecycle.sql

DO $$
DECLARE
  v_lounge uuid := '0d67a040-798d-4248-a7c8-61b4f1243c39';
  v_foreign_lounge uuid := '3d494eba-442a-4cf4-aee4-9389d917a88f';
  v_cashier uuid := 'b4cf216a-30a1-4a5e-8783-e1a1891e6463';
  v_owner uuid := 'd2f7e492-ad9c-4ebb-883d-37afdfde2e45';
  v_cola uuid := 'e2bc84ba-8fc8-43c7-afd6-f25ed914aeea';
  v_coffee uuid := '52d1ee24-7b6b-4b9d-bd5b-9bcb6254d222';
  v_pending_b1 uuid := 'b7a587d5-0e1f-4692-870d-a398934cb6d9'; -- PC 10, 2x Cola
  v_pending_b2 uuid := '9c71a90e-fe5b-4fe1-9df6-2c0c5198b78c'; -- PC 12, 1x Coffee
  v_order1 uuid := '250ccf0d-ca68-4edf-a891-55e69f321ed7';
  v_order2 uuid := 'a282408e-c324-4c68-9161-20378e270060';
  v_cola_before int;
  v_coffee_before int;
  v_cola_after int;
  v_coffee_after int;
  v_rows jsonb;
  v_row jsonb;
  v_active_view_cnt int;
  v_order_status text;
  v_bi_status text;
BEGIN
  -- Snapshot stock before lifecycle transitions
  SELECT stock_quantity INTO STRICT v_cola_before FROM public.extras WHERE id = v_cola;
  SELECT stock_quantity INTO STRICT v_coffee_before FROM public.extras WHERE id = v_coffee;

  IF has_table_privilege('anon','public.active_lounge_requests','SELECT')
     OR NOT EXISTS (SELECT FROM pg_class WHERE oid='public.active_lounge_requests'::regclass
                    AND reloptions @> ARRAY['security_invoker=true']) THEN
    RAISE EXCEPTION 'Live queue must preserve caller RLS and block anonymous reads';
  END IF;

  -- 1. Pending future bookings must NOT appear in live requests RPC or active_lounge_requests view
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);

  SELECT COALESCE(jsonb_agg(data), '[]'::jsonb) INTO v_rows
  FROM public.get_active_lounge_requests_page(v_lounge, 1, 50);

  IF EXISTS (
    SELECT 1 FROM jsonb_array_elements(v_rows) r
    WHERE r->>'id' IN ('canteen_' || v_order1::text, 'canteen_' || v_order2::text)
  ) THEN
    RAISE EXCEPTION 'Pending future booking canteen order leaked into live requests: %', v_rows;
  END IF;

  SELECT count(*) INTO v_active_view_cnt
  FROM public.active_lounge_requests
  WHERE request_id IN (v_order1, v_order2);
  IF v_active_view_cnt <> 0 THEN
    RAISE EXCEPTION 'Pending booking canteen order leaked into active_lounge_requests view';
  END IF;

  -- 2. Prematurely resolving a pending booking's canteen order must fail closed
  BEGIN
    PERFORM public.resolve_live_request('canteen_order', v_order1);
    RAISE EXCEPTION 'Pending booking canteen order was prematurely resolved';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'CANTEEN_ORDER_BOOKING_NOT_ACTIVE' THEN RAISE; END IF;
  END;

  -- 3. Rejecting pending booking #1 (PC 10, 2x Cola) must cancel its canteen order,
  --    booking_items, and restore Cola stock by +2 EXACTLY ONCE.
  PERFORM public.reject_manual_booking(v_pending_b1, 'QA rejection test', v_cashier);

  RESET ROLE;
  SELECT stock_quantity INTO STRICT v_cola_after FROM public.extras WHERE id = v_cola;
  IF v_cola_after <> v_cola_before + 2 THEN
    RAISE EXCEPTION 'Expected Cola stock % after rejection, got %', v_cola_before + 2, v_cola_after;
  END IF;

  SELECT status INTO STRICT v_order_status FROM public.canteen_orders WHERE id = v_order1;
  IF v_order_status <> 'cancelled' THEN
    RAISE EXCEPTION 'Expected canteen_order1 cancelled, got %', v_order_status;
  END IF;

  SELECT status INTO STRICT v_bi_status FROM public.booking_items WHERE booking_id = v_pending_b1 LIMIT 1;
  IF v_bi_status <> 'cancelled' THEN
    RAISE EXCEPTION 'Expected booking_items cancelled, got %', v_bi_status;
  END IF;

  -- Re-invoking helper directly must be a strict no-op (zero double restock!)
  IF private.cancel_unfulfilled_booking_canteen_orders(v_pending_b1) <> 0 THEN
    RAISE EXCEPTION 'Repeated cleanup re-cancelled an already cancelled order';
  END IF;
  SELECT stock_quantity INTO STRICT v_cola_after FROM public.extras WHERE id = v_cola;
  IF v_cola_after <> v_cola_before + 2 THEN
    RAISE EXCEPTION 'Double restock detected on Cola: expected %, got %', v_cola_before + 2, v_cola_after;
  END IF;

  -- Resolving cancelled order must fail closed
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);
  BEGIN
    PERFORM public.resolve_live_request('canteen_order', v_order1);
    RAISE EXCEPTION 'Cancelled canteen order was resolved';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM IS DISTINCT FROM 'CANTEEN_ORDER_CANCELLED' THEN RAISE; END IF;
  END;

  -- 4. Starting booking #2 (transition to in_progress) MUST surface its canteen order
  --    with real customer name (not Anonymous/Guest) and real room name, plus total_price.
  RESET ROLE;
  UPDATE public.bookings
  SET status = 'in_progress'::public.booking_status,
      checked_in_at = now(),
      actual_start_time = now()
  WHERE id = v_pending_b2;

  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', v_cashier::text, true);

  SELECT data INTO STRICT v_row
  FROM public.get_active_lounge_requests_page(v_lounge, 1, 50)
  WHERE data->>'id' = 'canteen_' || v_order2::text;

  IF COALESCE(v_row->>'user_name', '') IN ('', 'Anonymous', 'Guest', 'Walk-in Customer') THEN
    RAISE EXCEPTION 'Expected real customer name on active canteen order, got %', v_row->>'user_name';
  END IF;
  IF COALESCE(v_row->>'room_name', '') IN ('', 'Room') THEN
    RAISE EXCEPTION 'Expected real room name on active canteen order, got %', v_row->>'room_name';
  END IF;
  IF (v_row->>'total_price')::numeric IS DISTINCT FROM 45 THEN
    RAISE EXCEPTION 'Expected total_price 45, got %', v_row->>'total_price';
  END IF;

  -- 5. Cashier resolves active order #2 -> becomes completed and disappears from live queue;
  --    stock stays consumed (no restock!).
  PERFORM public.resolve_live_request('canteen_order', v_order2);

  IF EXISTS (
    SELECT 1 FROM public.get_active_lounge_requests_page(v_lounge, 1, 50)
    WHERE data->>'id' = 'canteen_' || v_order2::text
  ) THEN
    RAISE EXCEPTION 'Resolved canteen order remained in live queue';
  END IF;

  RESET ROLE;
  SELECT stock_quantity INTO STRICT v_coffee_after FROM public.extras WHERE id = v_coffee;
  IF v_coffee_after <> v_coffee_before THEN
    RAISE EXCEPTION 'Fulfilled Coffee order should not restock: expected %, got %', v_coffee_before, v_coffee_after;
  END IF;

  -- 6. Unfulfilled order on an upcoming booking cancelled by player restores stock once;
  --    fulfilled order on a booking NEVER restocks even if helper is called.
  IF private.cancel_unfulfilled_booking_canteen_orders(v_pending_b2) <> 0 THEN
    RAISE EXCEPTION 'Fulfilled order was cancelled by cleanup helper';
  END IF;
  SELECT stock_quantity INTO STRICT v_coffee_after FROM public.extras WHERE id = v_coffee;
  IF v_coffee_after <> v_coffee_before THEN
    RAISE EXCEPTION 'Fulfilled Coffee order restocked after cleanup call';
  END IF;

  -- 7. Foreign/unauthorized actor check on get_active_lounge_requests_page
  PERFORM set_config('role', 'authenticated', true);
  PERFORM set_config('request.jwt.claim.sub', '0108bb08-580a-4121-8988-7adb38b09b10', true);
  BEGIN
    PERFORM * FROM public.get_active_lounge_requests_page(v_lounge, 1, 20);
    RAISE EXCEPTION 'Foreign staff accessed another lounge requests';
  EXCEPTION WHEN SQLSTATE '42501' THEN
    IF SQLERRM IS DISTINCT FROM 'Not authorized for this lounge' THEN RAISE; END IF;
  END;

  -- 8. Privilege check: anon cannot execute get_active_lounge_requests_page or resolve_live_request
  RESET ROLE;
  IF has_function_privilege('anon', 'public.get_active_lounge_requests_page(uuid,integer,integer)', 'EXECUTE')
     OR has_function_privilege('anon', 'public.resolve_live_request(text,uuid)', 'EXECUTE') THEN
    RAISE EXCEPTION 'Unexpected anon execute grant';
  END IF;
END $$;

ROLLBACK;
