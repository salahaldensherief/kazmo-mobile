-- ============================================================================
-- Block 4: Deposit applies to every prepaid booking
--
-- Rule:
--   - Drop the date and two-hour clause from private.checkout_reservation_deposit.
--   - Flip lounges.require_deposit_for_future default to true and backfill
--     existing lounges to true.
--   - Keep future_deposit_percentage per lounge (default 20, range 0-100).
--   - Return remaining_at_lounge alongside deposit amount (deducted from total).
-- ============================================================================

ALTER TABLE public.lounges
  ALTER COLUMN require_deposit_for_future SET DEFAULT true;

UPDATE public.lounges
SET require_deposit_for_future = true
WHERE require_deposit_for_future IS DISTINCT FROM true;

CREATE OR REPLACE FUNCTION private.checkout_reservation_deposit(p_quote jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $body$
DECLARE
  v_lounge public.lounges%ROWTYPE;
  v_room jsonb;
  v_total numeric;
  v_voucher numeric := COALESCE((p_quote->>'voucher_discount')::numeric, 0);
  v_first boolean := true;
  v_amount numeric := 0;
  v_rooms jsonb := '[]'::jsonb;
  v_required boolean;
  v_final_total numeric := GREATEST(0, COALESCE((p_quote->>'final_total')::numeric, 0));
  v_remaining numeric := 0;
  v_activity_only boolean;
BEGIN
  SELECT * INTO STRICT v_lounge
  FROM public.lounges
  WHERE id = (p_quote->>'lounge_id')::uuid
  FOR SHARE;

  -- Block 4: the deposit applies to every prepaid ORDINARY booking when the
  -- lounge requires a deposit. A booking that settles through the no-deposit
  -- activity path (every requested room is an activity) is excluded explicitly
  -- here instead of relying on the lounge flag, so the activity settlement
  -- contract from 20261102162848 keeps working after the backfill.
  v_activity_only := jsonb_array_length(COALESCE(p_quote->'rooms', '[]'::jsonb)) > 0
    AND NOT EXISTS (
      SELECT 1
      FROM jsonb_array_elements(p_quote->'rooms') r
      WHERE NULLIF(r->>'activity_id', '') IS NULL
    );
  v_required := COALESCE(v_lounge.require_deposit_for_future, true)
    AND NOT v_activity_only;

  FOR v_room IN SELECT value FROM jsonb_array_elements(p_quote->'rooms') LOOP
    v_total := (v_room->>'discounted_subtotal')::numeric
      + CASE WHEN v_first THEN COALESCE((p_quote->>'extras_total')::numeric, 0) ELSE 0 END;
    v_first := false;
    v_total := GREATEST(0, v_total - v_voucher);
    v_voucher := GREATEST(
      0,
      v_voucher - (
        (v_room->>'discounted_subtotal')::numeric
        + CASE WHEN jsonb_array_length(v_rooms) = 0
            THEN COALESCE((p_quote->>'extras_total')::numeric, 0)
            ELSE 0
          END
      )
    );
    v_amount := v_amount + private.reservation_deposit_amount(
      v_total,
      v_required,
      v_lounge.future_deposit_percentage
    );
    v_rooms := v_rooms || jsonb_build_array(
      jsonb_build_object(
        'room_id', v_room->'room_id',
        'amount', private.reservation_deposit_amount(
          v_total,
          v_required,
          v_lounge.future_deposit_percentage
        )
      )
    );
  END LOOP;

  v_remaining := GREATEST(0, ROUND(v_final_total - v_amount, 2));

  RETURN jsonb_build_object(
    'required', v_required,
    'percentage', v_lounge.future_deposit_percentage,
    'amount', v_amount,
    'remaining_at_lounge', v_remaining,
    'bookings', v_rooms
  );
END;
$body$;

REVOKE ALL ON FUNCTION private.checkout_reservation_deposit(jsonb) FROM PUBLIC, anon, authenticated;

-- ----------------------------------------------------------------------------
-- Keep the no-deposit activity settlement path working after the backfill.
--
-- `fn_validate_and_clamp_booking_price` snapshots the deposit policy onto
-- activity bookings. With require_deposit_for_future now true everywhere, the
-- snapshot would mark every activity booking as deposit-required and
-- payment_after_play_allowed=false, which makes verify_booking_no_deposit_transfer
-- and start_booking_session's unpaid no-deposit branch reject. Patch the
-- activity-only snapshot so an activity booking keeps that path explicitly.
-- ----------------------------------------------------------------------------
DO $patch$
DECLARE s text;
BEGIN
  s := pg_get_functiondef('public.fn_validate_and_clamp_booking_price()'::regprocedure);
  IF position('l.require_deposit_for_future IS FALSE AND' IN s) = 0
     OR position('jsonb_build_object(''required'',l.require_deposit_for_future,''percentage'',l.future_deposit_percentage)' IN s) = 0 THEN
    RAISE EXCEPTION 'DEPOSIT_ACTIVITY_SNAPSHOT_PREIMAGE_MISMATCH';
  END IF;
  s := replace(s,
    'l.require_deposit_for_future IS FALSE AND',
    '(NEW.selected_activity_id IS NOT NULL OR l.require_deposit_for_future IS FALSE) AND');
  s := replace(s,
    'jsonb_build_object(''required'',l.require_deposit_for_future,''percentage'',l.future_deposit_percentage)',
    'jsonb_build_object(''required'',false,''percentage'',l.future_deposit_percentage)');
  EXECUTE s;
END $patch$;

-- The Dec 15 no-deposit activity exemption on sender_wallet_phone was gated by
-- require_deposit_for_future = false. Exclude the activity path explicitly so
-- it does not die when every lounge is backfilled to true.
DO $patch$
DECLARE s text;
BEGIN
  s := pg_get_functiondef('public.validate_booking_payment_policy()'::regprocedure);
  IF position('AND l.require_deposit_for_future IS FALSE' IN s) = 0 THEN
    RAISE EXCEPTION 'DEPOSIT_ACTIVITY_PAYMENT_POLICY_PREIMAGE_MISMATCH';
  END IF;
  s := replace(s,
    'AND l.require_deposit_for_future IS FALSE',
    'AND (l.require_deposit_for_future IS FALSE OR NEW.selected_activity_id IS NOT NULL)');
  EXECUTE s;
END $patch$;
