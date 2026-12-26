BEGIN;
CREATE OR REPLACE FUNCTION public.create_my_booking_checkout(p_hold_token uuid, p_room_requests jsonb, p_extra_items jsonb DEFAULT '[]'::jsonb, p_voucher_code text DEFAULT NULL::text, p_payment_method text DEFAULT 'cash'::text, p_sender_wallet_phone text DEFAULT NULL::text, p_receipt_url text DEFAULT NULL::text, p_transaction_reference text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_activity_quote_id uuid;
  v_saved_quote private.activity_checkout_quotes%ROWTYPE;
  v_confirmation_request jsonb;
  v_has_activity boolean;

  v_quote jsonb;
  v_lounge_id uuid;
  v_lounge_tz text := 'Africa/Cairo';
  v_local_now timestamp without time zone;
  v_start_at timestamp without time zone;
  v_end_at timestamp without time zone;
  v_duration_minutes integer;
  v_room jsonb;
  v_room_id uuid;
  v_room_name text;
  v_play_mode text;
  v_extra_controllers integer;
  v_room_price numeric;
  v_promo_discount numeric;
  v_voucher_discount numeric := 0;
  v_discount_amount numeric;
  v_discount_percentage numeric;
  v_discount_label text;
  v_primary boolean := true;
  v_booking_id uuid;
  v_primary_booking_id uuid;
  v_booking_ids jsonb := '[]'::jsonb;
  v_user_name text;
  v_user_phone text;
  v_clean_payment_method text := lower(btrim(COALESCE(p_payment_method, '')));
  v_clean_sender text := NULLIF(btrim(p_sender_wallet_phone), '');
  v_clean_receipt text := NULLIF(btrim(p_receipt_url), '');
  v_clean_transaction_ref text := NULLIF(btrim(p_transaction_reference), '');
  v_canteen_items jsonb := '[]'::jsonb;
  v_remaining_voucher numeric;
  v_voucher_share numeric;
  v_booking public.bookings%ROWTYPE;
  v_allocated integer;
  v_persisted_total numeric;
  v_credit_res jsonb;
  v_applied numeric := 0;
  v_active_count integer := 0;
  v_requested_rooms integer := 0;
  v_cap integer := public.max_active_bookings_per_player();
  v_blocking jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  PERFORM private.require_active_booking_actor();
  IF EXISTS(SELECT 1 FROM auth.users u WHERE u.id=v_user_id AND (u.banned_until>now() OR u.deleted_at IS NOT NULL)) THEN
    RAISE EXCEPTION 'ACTIVE_ACCOUNT_REQUIRED' USING ERRCODE='42501'; END IF;
  v_has_activity := EXISTS(SELECT 1 FROM jsonb_array_elements(p_room_requests) r WHERE NULLIF(r->>'activity_id','') IS NOT NULL);
  IF v_has_activity THEN
    SELECT NULLIF(r->>'activity_quote_id','')::uuid INTO v_activity_quote_id FROM jsonb_array_elements(p_room_requests) r
      WHERE NULLIF(r->>'activity_id','') IS NOT NULL LIMIT 1;
    IF v_activity_quote_id IS NULL OR EXISTS(SELECT 1 FROM jsonb_array_elements(p_room_requests) r
      WHERE NULLIF(r->>'activity_id','') IS NOT NULL AND (r->>'activity_quote_id') IS DISTINCT FROM v_activity_quote_id::text) THEN
      RAISE EXCEPTION 'ACTIVITY_QUOTE_REQUIRED' USING ERRCODE='22023'; END IF;
    SELECT * INTO v_saved_quote FROM private.activity_checkout_quotes WHERE id=v_activity_quote_id AND user_id=v_user_id AND hold_token=p_hold_token FOR UPDATE;
    IF NOT FOUND THEN RAISE EXCEPTION 'ACTIVITY_QUOTE_REQUIRED' USING ERRCODE='42501'; END IF;
    v_confirmation_request := jsonb_build_object(
      'rooms', p_room_requests,
      'extras', p_extra_items,
      'voucher', p_voucher_code,
      'method', p_payment_method,
      'sender', p_sender_wallet_phone,
      'receipt', p_receipt_url
    );
    IF v_saved_quote.result IS NOT NULL THEN
      IF v_saved_quote.confirmation_request IS DISTINCT FROM v_confirmation_request THEN
        RAISE EXCEPTION 'ACTIVITY_CHECKOUT_REPLAY_CONFLICT' USING ERRCODE='22023'; END IF;
      RETURN v_saved_quote.result || jsonb_build_object('replayed',true);
    END IF;
  END IF;

  IF v_clean_payment_method NOT IN ('cash', 'manual_transfer') THEN
    RAISE EXCEPTION 'Invalid payment method' USING ERRCODE = '22023';
  END IF;

  IF v_clean_payment_method = 'manual_transfer'
     AND v_clean_sender IS NULL THEN
    RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer'
      USING ERRCODE = '22023';
  END IF;

  IF v_has_activity THEN
    -- Match canonical hold/occupancy lock order before locking hold rows.
    -- This also protects a hold that expires while confirmation is in flight.
    PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(h.room_id::text,0))
    FROM public.booking_holds h WHERE h.hold_token=p_hold_token AND h.user_id=v_user_id
    ORDER BY h.room_id;
  END IF;

  PERFORM 1
  FROM public.booking_holds h
  WHERE h.hold_token = p_hold_token
    AND h.user_id = v_user_id
    AND h.released_at IS NULL
    AND h.expires_at > now()
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_HOLD_EXPIRED' USING ERRCODE = '55000';
  END IF;

  v_quote := private.build_my_booking_checkout_quote(
    v_user_id,
    p_hold_token,
    p_room_requests,
    p_extra_items,
    p_voucher_code
  );

  IF v_has_activity AND v_saved_quote.quote IS DISTINCT FROM v_quote THEN
    RAISE EXCEPTION 'CHECKOUT_PRICE_CHANGED'
      USING ERRCODE = 'P0409',
            DETAIL = jsonb_build_object(
              'code', 'CHECKOUT_PRICE_CHANGED',
              'old_price', (v_saved_quote.quote->>'final_total')::numeric,
              'new_price', (v_quote->>'final_total')::numeric
            )::text;
  END IF;

  v_lounge_id := (v_quote->>'lounge_id')::uuid;
  v_start_at := (v_quote->>'start_at')::timestamp;
  v_end_at := (v_quote->>'end_at')::timestamp;
  v_duration_minutes := (v_quote->>'duration_minutes')::integer;
  v_voucher_discount := COALESCE(
    (v_quote->>'voucher_discount')::numeric,
    0
  );

  -- M-05: Reject past start times in the lounge timezone
  SELECT COALESCE(NULLIF(btrim(l.timezone), ''), 'Africa/Cairo')
  INTO v_lounge_tz
  FROM public.lounges l
  WHERE l.id = v_lounge_id;

  v_local_now := now() AT TIME ZONE COALESCE(v_lounge_tz, 'Africa/Cairo');
  IF v_start_at <= v_local_now THEN
    RAISE EXCEPTION 'BOOKING_START_IN_PAST'
      USING ERRCODE = '22023',
            DETAIL = jsonb_build_object('code', 'BOOKING_START_IN_PAST')::text;
  END IF;

  SELECT
    p.full_name,
    p.phone
  INTO
    v_user_name,
    v_user_phone
  FROM public.profiles p
  WHERE p.id = v_user_id;

  -- Same key as enforce_active_bookings_cap, including across lounges.
  PERFORM pg_advisory_xact_lock(hashtextextended('active_cap:' || v_user_id::text, 0));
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
  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, '[]'::jsonb));
  IF v_active_count + v_requested_rooms > v_cap THEN
    RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap
      USING ERRCODE = 'P0001',
            DETAIL = jsonb_build_object(
              'code', 'ACTIVE_BOOKINGS_CAP_REACHED',
              'cap', v_cap,
              'active_bookings', v_blocking,
              'message_ar', format(
                'لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. لديك %s حجز/حجوزات نشطة: %s. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.',
                v_cap, v_active_count,
                COALESCE((SELECT string_agg(to_char((x->>'date')::date, 'YYYY-MM-DD') || ' ' || COALESCE(x->>'start_time', ''), '، ') FROM jsonb_array_elements(v_blocking) x), '')
              )
            )::text;
  END IF;
  PERFORM set_config('playspot.checkout_cap_managed', '1', true);
  FOR v_room IN
    SELECT r.value
    FROM jsonb_array_elements(v_quote->'rooms') WITH ORDINALITY r(value, ord)
    ORDER BY r.ord
  LOOP
    v_room_id := (v_room->>'room_id')::uuid;
    v_room_name := COALESCE(
      NULLIF(v_room->>'room_name_en', ''),
      NULLIF(v_room->>'room_name_ar', ''),
      ''
    );
    v_play_mode := v_room->>'play_mode';
    v_extra_controllers := COALESCE(
      (v_room->>'extra_controllers')::integer,
      0
    );
    v_room_price := COALESCE(
      (v_room->>'original_subtotal')::numeric,
      0
    );
    v_promo_discount := COALESCE(
      (v_room->>'promo_discount_amount')::numeric,
      0
    );

    v_discount_amount :=
      v_promo_discount;

    v_discount_percentage := CASE
      WHEN lower(COALESCE(v_room->>'discount_type', '')) = 'percentage'
      THEN COALESCE((v_room->>'discount_value')::numeric, 0)
      ELSE 0
    END;

    v_discount_label := NULLIF(v_room->>'discount_label', '');

    INSERT INTO public.bookings (
      user_id,
      room_id,
      selected_activity_id,
      lounge_id,
      date,
      start_time,
      end_time,
      room_price,
      addons_price,
      addons_total,
      total_price,
      status,
      user_name,
      user_phone,
      room_name,
      duration_minutes,
      play_mode,
      extra_controllers,
      payment_status,
      payment_method,
      discount_amount,
      discount_percentage,
      discount_reason,
      receipt_url,
      sender_wallet_phone,
      transaction_reference
    )
    VALUES (
      v_user_id,
      v_room_id,
      NULLIF(v_room->>'activity_id','')::uuid,
      v_lounge_id,
      v_start_at::date,
      v_start_at::time,
      v_end_at::time,
      v_room_price,
      0,
      0,
      GREATEST(0, v_room_price - v_discount_amount),
      'pending'::public.booking_status,
      v_user_name,
      v_user_phone,
      v_room_name,
      v_duration_minutes,
      v_play_mode,
      v_extra_controllers,
      'unpaid',
      v_clean_payment_method,
      v_discount_amount,
      v_discount_percentage,
      v_discount_label,
      v_clean_receipt,
      CASE
        WHEN v_clean_payment_method = 'manual_transfer'
        THEN v_clean_sender
        ELSE NULL
      END,
      CASE
        WHEN v_clean_payment_method = 'manual_transfer'
        THEN v_clean_transaction_ref
        ELSE NULL
      END
    )
    RETURNING id INTO v_booking_id;

    IF v_primary THEN
      v_primary_booking_id := v_booking_id;
    END IF;

    v_booking_ids :=
      v_booking_ids || jsonb_build_array(v_booking_id);

    v_primary := false;
  END LOOP;
  PERFORM set_config('playspot.checkout_cap_managed', '0', true);

  IF jsonb_array_length(COALESCE(v_quote->'extras', '[]'::jsonb)) > 0 THEN
    SELECT COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'extra_id', item.value->>'extra_id',
          'quantity', (item.value->>'quantity')::integer
        )
      ),
      '[]'::jsonb
    )
    INTO v_canteen_items
    FROM jsonb_array_elements(v_quote->'extras') item(value);

    PERFORM public.place_canteen_order(
      v_primary_booking_id,
      v_canteen_items,
      NULL
    );
  END IF;

  -- Extras are attached before allocating the voucher, so a fixed voucher can
  -- cover their price and spill across rooms without the row clamp losing it.
  v_remaining_voucher := v_voucher_discount;
  FOR v_booking IN
    SELECT b.* FROM jsonb_array_elements_text(v_booking_ids)
      WITH ORDINALITY ids(id, ord)
    JOIN public.bookings b ON b.id = ids.id::uuid
    ORDER BY ids.ord
    FOR UPDATE OF b
  LOOP
    v_voucher_share := LEAST(v_remaining_voucher, v_booking.total_price);
    IF v_voucher_share > 0 THEN
      UPDATE public.bookings
      SET discount_amount = COALESCE(v_booking.discount_amount, 0) + v_voucher_share,
          discount_reason = concat_ws(' + ', NULLIF(v_booking.discount_reason, ''), 'voucher'),
          applied_voucher_code = upper(btrim(p_voucher_code)),
          updated_at = now()
      WHERE id = v_booking.id;
      v_remaining_voucher := v_remaining_voucher - v_voucher_share;
    END IF;
  END LOOP;

  SELECT COALESCE(sum(b.total_price), 0)
  INTO v_persisted_total
  FROM public.bookings b
  WHERE b.id IN (SELECT value::uuid FROM jsonb_array_elements_text(v_booking_ids));
  IF v_remaining_voucher <> 0
     OR v_persisted_total IS DISTINCT FROM (v_quote->>'final_total')::numeric THEN
    RAISE EXCEPTION 'CHECKOUT_PRICE_CHANGED'
      USING ERRCODE = 'P0409',
            DETAIL = jsonb_build_object(
              'code', 'CHECKOUT_PRICE_CHANGED',
              'old_price', (v_quote->>'final_total')::numeric,
              'new_price', v_persisted_total
            )::text;
  END IF;

  IF NULLIF(btrim(p_voucher_code), '') IS NOT NULL THEN
    IF NOT public.consume_voucher_by_code(
      p_voucher_code,
      v_primary_booking_id
    ) THEN
      RAISE EXCEPTION 'VOUCHER_CONSUMPTION_FAILED'
        USING ERRCODE = '23514';
    END IF;
  END IF;

  UPDATE public.booking_holds
  SET released_at = now()
  WHERE hold_token = p_hold_token
    AND user_id = v_user_id
    AND released_at IS NULL;

  FOR v_booking IN
    SELECT b.* FROM jsonb_array_elements_text(v_booking_ids)
      WITH ORDINALITY ids(id, ord)
    JOIN public.bookings b ON b.id = ids.id::uuid
    ORDER BY ids.ord
  LOOP
    v_credit_res := public.apply_player_lounge_credit_to_booking(
      v_user_id, v_lounge_id, v_booking.id, v_booking.total_price
    );
    v_applied := v_applied + coalesce((v_credit_res->>'applied')::numeric,0);
  END LOOP;
  v_quote := v_quote || jsonb_build_object('credit_applied',v_applied,
    'payable_after_credit',greatest(0,v_persisted_total-v_applied));
  v_quote := v_quote || jsonb_build_object('reservation_deposit',
    private.checkout_reservation_deposit(v_quote));
  -- Persist the accepted per-room allocation after voucher and credit debits.
  IF v_clean_payment_method = 'manual_transfer' THEN
    WITH allocations AS (
      SELECT b.id, CASE WHEN (v_quote->'reservation_deposit'->>'required')::boolean
        THEN least(greatest(0, round(b.total_price - b.credit_applied, 2)),
                   greatest(0, round((d->>'amount')::numeric, 2)))
        ELSE 0 END AS due
      FROM public.bookings b
      JOIN jsonb_array_elements(v_quote->'reservation_deposit'->'bookings') d
        ON b.room_id = (d->>'room_id')::uuid
      WHERE b.id IN (SELECT value::uuid FROM jsonb_array_elements_text(v_booking_ids))
        AND d->>'amount' IS NOT NULL
    )
    UPDATE public.bookings b
    SET deposit_required = a.due > 0 AND a.due < b.total_price,
        deposit_amount = CASE WHEN a.due < b.total_price THEN a.due ELSE 0 END
    FROM allocations a WHERE b.id = a.id;
    GET DIAGNOSTICS v_allocated = ROW_COUNT;
    IF v_allocated <> jsonb_array_length(v_booking_ids) THEN
      RAISE EXCEPTION 'INVALID_DEPOSIT_ALLOCATION' USING ERRCODE = '23514';
    END IF;
  END IF;
  v_quote := jsonb_build_object(
    'success', true,
    'primary_booking_id', v_primary_booking_id,
    'booking_ids', v_booking_ids,
    'quote', v_quote
  );
  IF v_has_activity THEN
    UPDATE private.activity_checkout_quotes SET result=v_quote,confirmation_request=v_confirmation_request WHERE id=v_activity_quote_id;
  END IF;
  RETURN v_quote;
END;
$function$;
COMMIT;
