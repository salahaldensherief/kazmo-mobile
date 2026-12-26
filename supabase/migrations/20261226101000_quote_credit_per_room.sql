BEGIN;
CREATE OR REPLACE FUNCTION private.checkout_reservation_deposit(p_quote jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_lounge public.lounges%ROWTYPE;
  v_room jsonb;
  v_total numeric;
  v_voucher numeric := COALESCE((p_quote->>'voucher_discount')::numeric, 0);
  v_first boolean := true;
  v_amount numeric := 0;
  v_credit numeric := greatest(0,coalesce((p_quote->>'credit_applied')::numeric,0));
  v_room_due numeric;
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
    -- Credits are consumed in checkout room order, after voucher allocation.
    v_room_due := least(greatest(0,v_total-v_credit),
      private.reservation_deposit_amount(v_total,v_required,v_lounge.future_deposit_percentage));
    v_credit := greatest(0,v_credit-v_total);
    v_amount := v_amount + v_room_due;
    v_rooms := v_rooms || jsonb_build_array(
      jsonb_build_object('room_id',v_room->'room_id','amount',v_room_due)
    );
  END LOOP;

  v_remaining := GREATEST(0, ROUND(v_final_total - coalesce((p_quote->>'credit_applied')::numeric,0) - v_amount, 2));

  RETURN jsonb_build_object(
    'required', v_required,
    'percentage', v_lounge.future_deposit_percentage,
    'amount', v_amount,
    'remaining_at_lounge', v_remaining,
    'bookings', v_rooms
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.quote_my_booking_checkout(p_hold_token uuid, p_room_requests jsonb, p_extra_items jsonb DEFAULT '[]'::jsonb, p_voucher_code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_cash_unlock_threshold CONSTANT integer := 3;
  v_user_id uuid := auth.uid();
  v_quote jsonb;
  v_activity_quote_id uuid;
  v_lounge_id uuid;
  v_allow_cash boolean := false;
  v_require_prepaid boolean := false;
  v_completed_count integer := 0;
  v_remaining_for_cash integer := 3;
  v_cash_available boolean := false;
  v_final_total numeric := 0;
  v_credit_balance numeric := 0;
  v_credit_applied numeric := 0;
  v_payable_after_credit numeric := 0;
  v_active_count integer := 0;
  v_requested_rooms integer := 0;
  v_cap integer := public.max_active_bookings_per_player();
  v_blocking jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  PERFORM private.require_active_booking_actor();

  v_quote := private.build_my_booking_checkout_quote(
    v_user_id,
    p_hold_token,
    p_room_requests,
    p_extra_items,
    p_voucher_code
  );

  -- Activity branch (restored verbatim from the current definition).
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_room_requests) r WHERE NULLIF(r->>'activity_id','') IS NOT NULL) THEN
    INSERT INTO private.activity_checkout_quotes(user_id,hold_token,quote) VALUES(v_user_id,p_hold_token,v_quote) RETURNING id INTO v_activity_quote_id;
    v_quote := v_quote || jsonb_build_object('activity_quote_id',v_activity_quote_id);
  END IF;

  v_lounge_id := NULLIF(v_quote->>'lounge_id', '')::uuid;

  IF v_lounge_id IS NOT NULL THEN
    SELECT
      COALESCE(l.allow_cash_payment, false),
      COALESCE(l.require_prepaid_first_time, false)
    INTO v_allow_cash, v_require_prepaid
    FROM public.lounges l
    WHERE l.id = v_lounge_id;

    v_completed_count := public.count_completed_lounge_bookings(
      v_user_id,
      v_lounge_id
    );
  END IF;

  v_remaining_for_cash := GREATEST(0, v_cash_unlock_threshold - v_completed_count);
  v_cash_available :=
    COALESCE(v_allow_cash, false)
    AND NOT v_require_prepaid
    AND (v_completed_count >= v_cash_unlock_threshold);

  -- Active-bookings cap checked once for the whole checkout (existing active
  -- bookings + requested rooms), with a message naming the cap and the
  -- blocking bookings.
  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, '[]'::jsonb));
  SELECT count(*)::integer,
         COALESCE(jsonb_agg(jsonb_build_object(
           'id', b.id, 'date', b.date,
           'start_time', COALESCE(b.start_time, b.start_at),
           'status', b.status::text
         ) ORDER BY b.date, COALESCE(b.start_time, b.start_at)), '[]'::jsonb)
  INTO v_active_count, v_blocking
  FROM public.bookings b
  WHERE b.user_id = v_user_id
    AND b.status::text NOT IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show');

  IF v_active_count + v_requested_rooms > v_cap THEN
    RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap
      USING ERRCODE = 'P0001',
            DETAIL = jsonb_build_object(
              'code', 'ACTIVE_BOOKINGS_CAP_REACHED',
              'cap', v_cap,
              'active_bookings', v_blocking,
              'message_ar', format(
                'لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. لديك %s حجز/حجوزات نشطة: %s. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.',
                v_cap,
                v_active_count,
                COALESCE((
                  SELECT string_agg(
                    to_char((x->>'date')::date, 'YYYY-MM-DD') || ' ' || COALESCE(x->>'start_time', ''),
                    '، '
                  )
                  FROM jsonb_array_elements(v_blocking) x
                ), '')
              )
            )::text;
  END IF;

  -- Credit applied to this quote (capped at the final total).
  v_final_total := GREATEST(0, COALESCE((v_quote->>'final_total')::numeric, 0));
  IF v_lounge_id IS NOT NULL THEN
    v_credit_balance := public.get_player_lounge_credit_balance(v_user_id, v_lounge_id);
  END IF;
  v_credit_applied := ROUND(LEAST(GREATEST(0, v_credit_balance), v_final_total), 2);
  v_payable_after_credit := GREATEST(0, ROUND(v_final_total - v_credit_applied, 2));

  v_quote := v_quote || jsonb_build_object('reservation_deposit',
    private.checkout_reservation_deposit(v_quote || jsonb_build_object('credit_applied',v_credit_applied)));

  RETURN v_quote || jsonb_build_object(
    'allow_cash_payment', COALESCE(v_allow_cash, false),
    'require_prepaid_first_time', v_require_prepaid,
    'completed_bookings_at_lounge', v_completed_count,
    'cash_unlock_threshold', v_cash_unlock_threshold,
    'remaining_bookings_for_cash', v_remaining_for_cash,
    'cash_available', v_cash_available,
    'lounge_credit_balance', v_credit_balance,
    'credit_applied', v_credit_applied,
    'payable_after_credit', v_payable_after_credit
  );
END;
$function$;
COMMIT;
