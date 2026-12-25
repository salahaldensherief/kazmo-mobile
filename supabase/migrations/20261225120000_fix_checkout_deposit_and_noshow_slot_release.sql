-- ============================================================================
-- Migration: 20261225120000_fix_checkout_deposit_and_noshow_slot_release.sql
-- Fixes two production E2E defects discovered during full-cycle testing:
--   1. create_my_booking_checkout did not persist deposit_required /
--      deposit_amount on ordinary manual_transfer bookings, causing
--      verify_booking_deposit_transfer to fail with
--      BOOKING_NOT_READY_FOR_VERIFIED_DEPOSIT and cancel_my_booking to refund 0.
--   2. bookings_room_booking_period_excl, acquire_booking_hold, and
--      get_room_bookings_for_date did not exclude 'no_show', preventing a room
--      slot from being rebooked after a no-show.
-- ============================================================================

-- 1. Persist reservation_deposit on manual_transfer bookings in create_my_booking_checkout
DO $patch$
DECLARE
  v_def text;
  v_old text;
  v_new text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname = 'create_my_booking_checkout'
    AND p.pronargs = 8;

  IF v_def IS NULL OR position('checkout_reservation_deposit' IN v_def) > 0 THEN
    RETURN;
  END IF;

  v_def := replace(
    v_def,
    'v_credit_res jsonb;',
    'v_credit_res jsonb; v_deposit jsonb;'
  );

  v_old := $o$  RETURN jsonb_build_object(
    'success', true,
    'primary_booking_id', v_primary_booking_id,
    'booking_ids', v_booking_ids,
    'quote', v_quote
  );$o$;

  v_new := $n$  IF v_clean_payment_method = 'manual_transfer' THEN
    v_deposit := COALESCE(v_quote->'reservation_deposit', private.checkout_reservation_deposit(v_quote));
    IF v_deposit IS NOT NULL AND jsonb_typeof(v_deposit) = 'object' THEN
      v_quote := v_quote || jsonb_build_object('reservation_deposit', v_deposit);
      IF COALESCE((v_deposit->>'required')::boolean, false) THEN
        UPDATE public.bookings b
        SET deposit_required = (
              LEAST(GREATEST(0, ROUND(b.total_price - COALESCE(b.credit_applied, 0), 2)), ROUND(COALESCE((d.value->>'amount')::numeric, 0), 2)) > 0
              AND LEAST(GREATEST(0, ROUND(b.total_price - COALESCE(b.credit_applied, 0), 2)), ROUND(COALESCE((d.value->>'amount')::numeric, 0), 2)) < b.total_price
            ),
            deposit_amount = CASE
              WHEN LEAST(GREATEST(0, ROUND(b.total_price - COALESCE(b.credit_applied, 0), 2)), ROUND(COALESCE((d.value->>'amount')::numeric, 0), 2)) > 0
               AND LEAST(GREATEST(0, ROUND(b.total_price - COALESCE(b.credit_applied, 0), 2)), ROUND(COALESCE((d.value->>'amount')::numeric, 0), 2)) < b.total_price
              THEN LEAST(GREATEST(0, ROUND(b.total_price - COALESCE(b.credit_applied, 0), 2)), ROUND(COALESCE((d.value->>'amount')::numeric, 0), 2))
              ELSE 0
            END
        FROM jsonb_array_elements(COALESCE(v_deposit->'bookings', '[]'::jsonb)) d(value)
        WHERE b.id IN (SELECT value::uuid FROM jsonb_array_elements_text(v_booking_ids))
          AND b.room_id = (d.value->>'room_id')::uuid;
      END IF;
    END IF;
  END IF;
  RETURN jsonb_build_object(
    'success', true,
    'primary_booking_id', v_primary_booking_id,
    'booking_ids', v_booking_ids,
    'quote', v_quote
  );$n$;

  IF position(v_old IN v_def) > 0 THEN
    v_def := replace(v_def, v_old, v_new);
    EXECUTE v_def;
  END IF;
END;
$patch$;

-- 2. Exclude 'no_show' from booking overlap constraint, acquire_booking_hold, and get_room_bookings_for_date
ALTER TABLE public.bookings DROP CONSTRAINT IF EXISTS bookings_room_booking_period_excl;
ALTER TABLE public.bookings
  ADD CONSTRAINT bookings_room_booking_period_excl
  EXCLUDE USING gist (room_id WITH =, cashier_capacity_period WITH &&)
  WHERE (
    status <> ALL (ARRAY['cancelled'::public.booking_status, 'rejected'::public.booking_status, 'no_show'::public.booking_status])
    AND room_id IS NOT NULL
    AND cashier_capacity_period IS NOT NULL
  );

DO $patch$
DECLARE
  v_def text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname = 'acquire_booking_hold';
  IF v_def IS NOT NULL AND position($$ARRAY['cancelled'::public.booking_status, 'rejected'::public.booking_status]$$ IN v_def) > 0 THEN
    v_def := replace(
      v_def,
      $$ARRAY['cancelled'::public.booking_status, 'rejected'::public.booking_status]$$,
      $$ARRAY['cancelled'::public.booking_status, 'rejected'::public.booking_status, 'no_show'::public.booking_status]$$
    );
    EXECUTE v_def;
  END IF;

  SELECT pg_get_functiondef(p.oid) INTO v_def
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname = 'get_room_bookings_for_date';
  IF v_def IS NOT NULL AND position($$AND b.status NOT IN ('cancelled', 'rejected')$$ IN v_def) > 0 THEN
    v_def := replace(
      v_def,
      $$AND b.status NOT IN ('cancelled', 'rejected')$$,
      $$AND b.status NOT IN ('cancelled', 'rejected', 'no_show')$$
    );
    EXECUTE v_def;
  END IF;
END;
$patch$;
