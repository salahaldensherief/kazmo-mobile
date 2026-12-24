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
BEGIN
  SELECT * INTO STRICT v_lounge
  FROM public.lounges
  WHERE id = (p_quote->>'lounge_id')::uuid
  FOR SHARE;

  -- Block 4: Deposit applies to every prepaid booking when the lounge requires
  -- a deposit, regardless of whether the booking is same-day or future.
  v_required := COALESCE(v_lounge.require_deposit_for_future, true);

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
