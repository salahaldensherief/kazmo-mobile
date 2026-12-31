-- Preserve the installed pricing and hold checks. The legacy builder returns
-- one priced extra per input in request order. Fail closed if that changes.
alter function private.build_my_booking_checkout_quote(uuid,uuid,jsonb,jsonb,text)
  rename to price_booking_before_room_extras;
revoke all on function private.price_booking_before_room_extras(uuid,uuid,jsonb,jsonb,text) from public,anon,authenticated;

create function private.build_my_booking_checkout_quote(
 p_user_id uuid, p_hold_token uuid, p_room_requests jsonb,
 p_extra_items jsonb default '[]', p_voucher_code text default null
) returns jsonb language plpgsql security definer set search_path='' as $$
declare
  q jsonb;
  items jsonb := '[]';
  target uuid;
  priced jsonb;
  requested jsonb;
  pos integer := 0;
  deposit_rooms jsonb;
begin
  q := private.price_booking_before_room_extras(p_user_id,p_hold_token,p_room_requests,p_extra_items,p_voucher_code);
  if coalesce(jsonb_array_length(p_extra_items),0)=0 then return q; end if;
  if jsonb_array_length(p_extra_items) is distinct from jsonb_array_length(q->'extras') then
    raise exception 'EXTRA_QUOTE_MISMATCH';
  end if;
  for requested in select value from jsonb_array_elements(p_extra_items) loop
    priced := q->'extras'->pos;
    pos := pos+1;
    if (priced->>'extra_id')::uuid is distinct from
       coalesce(requested->>'extra_id',requested->>'id',requested->>'product_id')::uuid
       or (priced->>'quantity')::int is distinct from coalesce((requested->>'quantity')::int,1) then
      raise exception 'EXTRA_QUOTE_MISMATCH';
    end if;
    target := coalesce(requested->>'room_id',q->'rooms'->0->>'room_id')::uuid;
    if not exists(select from jsonb_array_elements(p_room_requests) r where (r->>'room_id')::uuid=target)
       or (select count(*) from jsonb_array_elements(q->'rooms') r where (r->>'room_id')::uuid=target)<>1 then
      raise exception 'INVALID_EXTRA_ROOM' using errcode='22023';
    end if;
    items := items || jsonb_build_array(priced || jsonb_build_object('room_id',target));
  end loop;
  if exists (
    select from jsonb_array_elements(items) i join public.extras e on e.id=(i->>'extra_id')::uuid
    where e.track_stock group by e.id,e.stock_quantity
    having sum((i->>'quantity')::int)>coalesce(e.stock_quantity,0)
  ) then raise exception 'Extra has insufficient stock' using errcode='23514'; end if;

  q := q || jsonb_build_object('extras',items);
  -- The deposit helper adds extras_total to room one. Use a separate input
  -- with each room's priced extras included once, preserving voucher order.
  select jsonb_agg(r || jsonb_build_object('discounted_subtotal',
    (r->>'discounted_subtotal')::numeric + coalesce((
      select sum((i->>'total_price')::numeric) from jsonb_array_elements(items) i
      where (i->>'room_id')::uuid=(r->>'room_id')::uuid),0)) order by ord)
    into deposit_rooms from jsonb_array_elements(q->'rooms') with ordinality rooms(r,ord);
  return q || jsonb_build_object('reservation_deposit',private.checkout_reservation_deposit(
    q || jsonb_build_object('extras_total',0,'rooms',deposit_rooms)));
end $$;
revoke all on function private.build_my_booking_checkout_quote(uuid,uuid,jsonb,jsonb,text) from public,anon,authenticated;

CREATE OR REPLACE FUNCTION public.quote_my_booking_checkout(p_hold_token uuid, p_room_requests jsonb, p_extra_items jsonb DEFAULT '[]'::jsonb, p_voucher_code text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid(); v_quote jsonb; v_activity_quote_id uuid; v_lounge_id uuid;
  v_final_total numeric := 0; v_credit_balance numeric := 0; v_credit_applied numeric := 0; v_payable_after_credit numeric := 0;
  v_deposit jsonb; v_deposit_amount numeric := 0;
  v_active_count integer := 0; v_requested_rooms integer := 0;
  v_cap integer := public.max_active_bookings_per_player(); v_blocking jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000'; END IF;
  PERFORM private.require_active_booking_actor();
  v_quote := private.build_my_booking_checkout_quote(v_user_id, p_hold_token, p_room_requests, p_extra_items, p_voucher_code);
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_room_requests) r WHERE NULLIF(r->>'activity_id','') IS NOT NULL) THEN
    INSERT INTO private.activity_checkout_quotes(user_id,hold_token,quote) VALUES(v_user_id,p_hold_token,v_quote) RETURNING id INTO v_activity_quote_id;
    v_quote := v_quote || jsonb_build_object('activity_quote_id',v_activity_quote_id);
  END IF;
  v_lounge_id := NULLIF(v_quote->>'lounge_id', '')::uuid;
  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, '[]'::jsonb));
  SELECT count(*)::integer, COALESCE(jsonb_agg(jsonb_build_object('id', b.id, 'date', b.date, 'start_time', COALESCE(b.start_time, b.start_at), 'status', b.status::text) ORDER BY b.date, COALESCE(b.start_time, b.start_at)), '[]'::jsonb)
  INTO v_active_count, v_blocking FROM public.bookings b
  WHERE b.user_id = v_user_id AND b.status::text NOT IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show');
  IF v_active_count + v_requested_rooms > v_cap THEN
    RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap USING ERRCODE = 'P0001',
      DETAIL = jsonb_build_object('code', 'ACTIVE_BOOKINGS_CAP_REACHED', 'cap', v_cap, 'active_bookings', v_blocking,
        'message_ar', format('لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. لديك %s حجز/حجوزات نشطة: %s. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.',
          v_cap, v_active_count, COALESCE((SELECT string_agg(to_char((x->>'date')::date, 'YYYY-MM-DD') || ' ' || COALESCE(x->>'start_time', ''), '، ') FROM jsonb_array_elements(v_blocking) x), '')))::text;
  END IF;
  v_final_total := GREATEST(0, COALESCE((v_quote->>'final_total')::numeric, 0));
  IF v_lounge_id IS NOT NULL THEN v_credit_balance := public.get_player_lounge_credit_balance(v_user_id, v_lounge_id); END IF;
  v_credit_applied := ROUND(LEAST(GREATEST(0, v_credit_balance), v_final_total), 2);
  v_payable_after_credit := GREATEST(0, ROUND(v_final_total - v_credit_applied, 2));
  v_deposit := COALESCE(v_quote->'reservation_deposit', private.checkout_reservation_deposit(v_quote));
  IF v_deposit IS NOT NULL AND jsonb_typeof(v_deposit) = 'object' THEN
    v_deposit_amount := GREATEST(0, COALESCE((v_deposit->>'amount')::numeric, 0));
    v_deposit := v_deposit || jsonb_build_object('remaining_at_lounge', GREATEST(0, ROUND(v_payable_after_credit - v_deposit_amount, 2)));
    v_quote := v_quote || jsonb_build_object('reservation_deposit', v_deposit);
  END IF;
  RETURN v_quote || private.evaluate_player_cash_eligibility(v_user_id,v_lounge_id,v_requested_rooms) || jsonb_build_object(
    'lounge_credit_balance', v_credit_balance, 'credit_applied', v_credit_applied, 'payable_after_credit', v_payable_after_credit
  );
END; $function$;

CREATE OR REPLACE FUNCTION public.create_my_booking_checkout(p_hold_token uuid, p_room_requests jsonb, p_extra_items jsonb DEFAULT '[]'::jsonb, p_voucher_code text DEFAULT NULL::text, p_payment_method text DEFAULT 'cash'::text, p_sender_wallet_phone text DEFAULT NULL::text, p_receipt_url text DEFAULT NULL::text, p_transaction_reference text DEFAULT NULL::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_quote jsonb;
  v_lounge_id uuid;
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
  v_clean_receipt text := NULLIF(btrim(p_receipt_url), ''); v_clean_transaction_ref text := NULLIF(btrim(p_transaction_reference), '');
  v_canteen_items jsonb := '[]'::jsonb;
  v_remaining_voucher numeric;
  v_voucher_share numeric;
  v_booking public.bookings%ROWTYPE;
  v_persisted_total numeric;
  v_credit_res jsonb; v_deposit jsonb;
  v_active_count integer := 0;
  v_requested_rooms integer := 0;
  v_cap integer := public.max_active_bookings_per_player();
  v_blocking jsonb := '[]'::jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  PERFORM private.require_active_booking_actor();

  IF v_clean_payment_method NOT IN ('cash', 'manual_transfer') THEN
    RAISE EXCEPTION 'Invalid payment method' USING ERRCODE = '22023';
  END IF;

  IF v_clean_payment_method = 'manual_transfer'
     AND v_clean_sender IS NULL THEN
    RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer'
      USING ERRCODE = '22023';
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

  v_lounge_id := (v_quote->>'lounge_id')::uuid;
  IF v_clean_payment_method = 'cash' THEN
    PERFORM private.evaluate_player_cash_eligibility(v_user_id,v_lounge_id,jsonb_array_length(v_quote->'rooms'),NULL,true);
  END IF;
  v_start_at := (v_quote->>'start_at')::timestamp;
  v_end_at := (v_quote->>'end_at')::timestamp;
  v_duration_minutes := (v_quote->>'duration_minutes')::integer;
  v_voucher_discount := COALESCE(
    (v_quote->>'voucher_discount')::numeric,
    0
  );

  SELECT
    p.full_name,
    p.phone
  INTO
    v_user_name,
    v_user_phone
  FROM public.profiles p
  WHERE p.id = v_user_id;

  SELECT count(*)::integer, COALESCE(jsonb_agg(jsonb_build_object('id', b.id, 'date', b.date, 'start_time', COALESCE(b.start_time, b.start_at), 'status', b.status::text) ORDER BY b.date, COALESCE(b.start_time, b.start_at)), '[]'::jsonb)
  INTO v_active_count, v_blocking FROM public.bookings b WHERE b.user_id = v_user_id AND b.status::text NOT IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show');
  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, '[]'::jsonb));
  IF v_active_count + v_requested_rooms > v_cap THEN RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap USING ERRCODE = 'P0001', DETAIL = jsonb_build_object('code', 'ACTIVE_BOOKINGS_CAP_REACHED', 'cap', v_cap, 'active_bookings', v_blocking, 'message_ar', format('لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه.', v_cap))::text; END IF;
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
      CASE WHEN v_clean_payment_method = 'manual_transfer' THEN v_clean_sender ELSE NULL END, CASE WHEN v_clean_payment_method = 'manual_transfer' THEN v_clean_transaction_ref ELSE NULL END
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

  -- Acquire shared inventory in a stable order across room groups.
  PERFORM e.id FROM public.extras e
  WHERE e.lounge_id = v_lounge_id AND e.track_stock
    AND e.id IN (SELECT (i->>'extra_id')::uuid FROM jsonb_array_elements(v_quote->'extras') i)
  ORDER BY e.id FOR UPDATE;

  FOR v_booking IN
    SELECT b.* FROM public.bookings b
    JOIN jsonb_array_elements_text(v_booking_ids) ids ON b.id=ids.value::uuid
    ORDER BY b.room_id
  LOOP
    SELECT jsonb_agg(jsonb_build_object('extra_id',i->>'extra_id','quantity',(i->>'quantity')::integer) ORDER BY i->>'extra_id')
    INTO v_canteen_items FROM jsonb_array_elements(v_quote->'extras') i
    WHERE (i->>'room_id')::uuid = v_booking.room_id;
    IF v_canteen_items IS NOT NULL THEN
      PERFORM public.place_canteen_order(v_booking.id,v_canteen_items,NULL);
    END IF;
  END LOOP;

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
    RAISE EXCEPTION 'CHECKOUT_PRICE_CHANGED' USING ERRCODE = '40001';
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

  FOR v_booking IN SELECT b.* FROM jsonb_array_elements_text(v_booking_ids) WITH ORDINALITY ids(id, ord) JOIN public.bookings b ON b.id = ids.id::uuid ORDER BY ids.ord LOOP
    v_credit_res := public.apply_player_lounge_credit_to_booking(v_user_id, v_lounge_id, v_booking.id, v_booking.total_price);
  END LOOP;
  IF v_clean_payment_method = 'manual_transfer' THEN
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
  );
END;
$function$;
