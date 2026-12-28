-- Existing lounges retain their explicit choice.
alter table public.lounges alter column require_prepaid_first_time set default false;

create or replace function private.evaluate_player_cash_eligibility(
  p_user_id uuid, p_lounge_id uuid, p_requested_room_count integer default 1,
  p_exclude uuid default null, p_enforce boolean default false
) returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare
  v_strike_threshold constant integer := 2;
  v_rehab_threshold constant integer := 2;
  v_strict_threshold constant integer := 3;
  v_allow boolean;
  v_strict boolean;
  v_grace integer;
  v_completed integer;
  v_strikes integer := 0;
  v_last timestamptz;
  v_rehab integer := 0;
  v_remaining integer := 0;
  v_trust text := 'trusted';
  v_reason text;
  v_detail text;
begin
  if p_user_id is null or coalesce(p_requested_room_count,0)<1 then
    raise exception 'INVALID_CASH_REQUEST';
  end if;
  if p_enforce then
    perform pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_user_id::text, 82317));
  end if;
  select allow_cash_payment, require_prepaid_first_time, no_show_grace_minutes
    into v_allow,v_strict,v_grace from public.lounges where id=p_lounge_id;
  v_completed := public.count_completed_lounge_bookings(p_user_id,p_lounge_id);
  select count(*),max(coalesce(no_show_recorded_at,updated_at)) into v_strikes,v_last
    from public.bookings where user_id=p_user_id and status='no_show'
      and coalesce(no_show_recorded_at,updated_at)>=now()-interval '90 days';
  if v_last is not null then
    select count(distinct (date+coalesce(start_time,start_at))) into v_rehab
      from public.bookings where user_id=p_user_id and status='completed'
        and (date+coalesce(start_time,start_at)) at time zone 'Africa/Cairo' > v_last
        and (payment_method='manual_transfer' or deposit_paid or payment_status::text in ('paid','partial'));
    if v_rehab >= v_rehab_threshold then
      v_strikes := 0;
    elsif v_strikes >= v_strike_threshold then
      v_trust := 'deposit_required';
    else
      v_trust := 'warned';
    end if;
  end if;
  if not coalesce(v_allow,false) then
    v_reason := 'CASH_PAYMENT_DISABLED';
    v_detail := 'الدفع نقدًا غير متاح في هذه الصالة.';
  elsif v_strict then
    v_remaining := greatest(0,v_strict_threshold-v_completed);
    if v_remaining>0 then
      v_reason := 'CASH_REQUIRES_COMPLETED_BOOKINGS';
      v_detail := format('عدد الحجوزات المتبقية لتفعيل الدفع نقدًا في هذه الصالة: %s.',v_remaining);
    end if;
  elsif p_requested_room_count>1 then
    v_reason := 'CASH_MULTI_ROOM_REQUIRES_DEPOSIT';
    v_detail := 'يتطلب حجز أكثر من غرفة دفع عربون.';
  elsif v_trust='deposit_required' then
    v_remaining := v_rehab_threshold-v_rehab;
    v_reason := 'NO_SHOW_DEPOSIT_REQUIRED';
    v_detail := format('بسبب الغياب، عدد الحجوزات المدفوعة مسبقًا المتبقية: %s.',v_remaining);
  elsif exists(select 1 from public.bookings where user_id=p_user_id and payment_method='cash'
      and status in ('pending','upcoming','in_progress') and id is distinct from p_exclude) then
    v_reason := 'CASH_ACTIVE_BOOKING_LIMIT_REACHED';
    v_detail := 'لديك حجز نقدي نشط. يتطلب الحجز الآخر دفع عربون.';
  end if;
  if p_enforce and v_reason is not null then
    raise exception using message=v_reason,detail=v_detail,errcode='P0001';
  end if;
  return jsonb_build_object('cash_available',v_reason is null,'cash_block_reason',v_reason,
    'cash_trust_status',v_trust,'no_show_strikes_count',v_strikes,
    'remaining_bookings_for_cash',v_remaining,'no_show_grace_minutes',v_grace,
    'allow_cash_payment',coalesce(v_allow,false),'require_prepaid_first_time',coalesce(v_strict,false),
    'cash_unlock_threshold',v_strict_threshold,'completed_bookings_at_lounge',v_completed);
end $$;
revoke all on function private.evaluate_player_cash_eligibility(uuid,uuid,integer,uuid,boolean) from public, anon, authenticated;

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

CREATE OR REPLACE FUNCTION public.validate_booking_payment_policy()
 RETURNS trigger
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_allow_cash boolean;
  v_require_prepaid_first_time boolean;
  v_has_transfer_destination boolean;
  v_is_walkin_or_open_time boolean := (NEW.user_id IS NULL OR COALESCE(NEW.is_open_time, false) = true);
BEGIN
  SELECT COALESCE(l.allow_cash_payment, false), COALESCE(l.require_prepaid_first_time, false),
    (NULLIF(btrim(COALESCE(l.vodafone_cash_number, '')), '') IS NOT NULL
     OR NULLIF(btrim(COALESCE(l.wallet_number, '')), '') IS NOT NULL
     OR NULLIF(btrim(COALESCE(l.instapay_account, '')), '') IS NOT NULL
     OR NULLIF(btrim(COALESCE(l.instapay_handle, '')), '') IS NOT NULL)
  INTO v_allow_cash, v_require_prepaid_first_time, v_has_transfer_destination
  FROM public.lounges l WHERE l.id = NEW.lounge_id;

  IF NEW.payment_method = 'cash' AND NOT v_is_walkin_or_open_time THEN
    PERFORM private.evaluate_player_cash_eligibility(NEW.user_id,NEW.lounge_id,1,
      CASE WHEN TG_OP='UPDATE' THEN OLD.id END,true);
  END IF;

  IF NEW.payment_method = 'manual_transfer' AND COALESCE(v_has_transfer_destination, false) = false THEN
    RAISE EXCEPTION 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED' USING ERRCODE = 'P0001',
      DETAIL = 'لم تُكمل الصالة إعداد بيانات الدفع بعد، ولا يمكنها استقبال التحويلات حالياً.';
  END IF;
  IF NEW.payment_method = 'manual_transfer' AND NULLIF(btrim(NEW.sender_wallet_phone), '') IS NULL
     AND NOT (NEW.selected_activity_id IS NOT NULL AND (
       (TG_OP = 'INSERT' AND EXISTS(SELECT 1 FROM public.lounges l WHERE l.id = NEW.lounge_id AND (l.require_deposit_for_future IS FALSE OR NEW.selected_activity_id IS NOT NULL) AND (l.require_prepaid_first_time IS FALSE OR NOT NEW.is_first_booking)))
       OR (TG_OP = 'UPDATE' AND OLD.deposit_required IS FALSE AND OLD.pricing_snapshot->'reservation_deposit_policy'->>'required' = 'false'))) THEN
    RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer';
  END IF;
  RETURN NEW;
END;
$function$;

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

CREATE OR REPLACE FUNCTION public.get_all_bookings_admin(p_lounge_id uuid DEFAULT NULL::uuid, p_status text DEFAULT NULL::text, p_limit integer DEFAULT 50, p_offset integer DEFAULT 0, p_search text DEFAULT NULL::text, p_payment_status text DEFAULT NULL::text, p_date date DEFAULT NULL::date)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'pg_temp'
AS $function$
DECLARE
  v_super boolean;
  v_lounge_ids uuid[];
  v_target_lounge uuid;
  v_result JSONB;
BEGIN
  PERFORM private.require_active_booking_actor();
  IF p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 1000 OR p_offset IS NULL OR p_offset < 0 THEN
    RAISE EXCEPTION 'INVALID_BOOKING_PAGE' USING ERRCODE='22023';
  END IF;
  v_super := public.is_super_admin();
  IF p_lounge_id IS NOT NULL AND v_super IS NOT TRUE
    AND public.has_lounge_permission(p_lounge_id, 'bookings.view') IS NOT TRUE THEN
    RAISE EXCEPTION 'BOOKING_READ_PERMISSION_DENIED' USING ERRCODE='42501';
  END IF;
  v_target_lounge := p_lounge_id;
  IF v_super IS NOT TRUE THEN
    SELECT COALESCE(array_agg(l.id), '{}'::uuid[]) INTO v_lounge_ids
    FROM public.lounges l WHERE public.has_lounge_permission(l.id, 'bookings.view') IS TRUE;
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'id', b.id,
      'out_booking_id', b.id,
      'user_id', b.user_id,
          'cash_warning', CASE WHEN b.payment_method='cash' AND b.user_id IS NOT NULL
            THEN (private.evaluate_player_cash_eligibility(b.user_id,b.lounge_id)->>'no_show_strikes_count')::int > 0
            ELSE false END,
      'lounge_id', b.lounge_id,
      'room_id', b.room_id,
      'user_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
      'customer_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
      'user_phone', COALESCE(b.user_phone, p.phone),
      'customer_phone', COALESCE(b.user_phone, p.phone),
      'user_email', p.email,
      'customer_email', p.email,
      'room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
      'out_room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
      'controllers_count', r.controllers_count,
      'screen_size', r.screen_size,
      'out_booking_date', b.date,
      'date', b.date,
      'scheduled_start_utc', CASE
        WHEN b.date IS NOT NULL AND COALESCE(b.start_time, b.start_at) IS NOT NULL
        THEN ((b.date + COALESCE(b.start_time, b.start_at)) AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo'))
        ELSE NULL
      END,
      'scheduled_end_utc', CASE
        WHEN b.date IS NOT NULL AND COALESCE(b.end_time, b.end_at) IS NOT NULL
        THEN (
          CASE
            WHEN COALESCE(b.start_time, b.start_at) IS NOT NULL
                 AND COALESCE(b.end_time, b.end_at) < COALESCE(b.start_time, b.start_at)
            THEN ((b.date + 1) + COALESCE(b.end_time, b.end_at))
            ELSE (b.date + COALESCE(b.end_time, b.end_at))
          END
          AT TIME ZONE COALESCE(l.timezone, 'Africa/Cairo')
        )
        ELSE NULL
      END,
      'out_start_time', COALESCE(b.start_time, b.start_at),
      'start_time', COALESCE(b.start_time, b.start_at),
      'out_end_time', COALESCE(b.end_time, b.end_at),
      'end_time', COALESCE(b.end_time, b.end_at),
      'duration_minutes', b.duration_minutes,
      'status', b.status,
      'out_booking_status', b.status,
      'confirmation_status', b.confirmation_status,
      'payment_status', b.payment_status,
      'out_payment_status', b.payment_status,
      'payment_method', b.payment_method,
      'out_payment_method', b.payment_method
    ) || jsonb_build_object(
      'total_price', b.total_price,
      'out_total_price', b.total_price,
      'addons_price', b.addons_price,
      'out_addons_price', b.addons_price,
      'credit_applied', COALESCE(b.credit_applied, 0),
      'deposit_required', COALESCE(b.deposit_required, false),
      'deposit_amount', COALESCE(b.deposit_amount, 0),
      'deposit_paid', COALESCE(b.deposit_paid, false),
      'deposit_forfeited', COALESCE(b.deposit_forfeited, false),
      'deposit_forfeited_reason', b.deposit_forfeited_reason,
      'no_show_reason', b.no_show_reason,
      'transaction_reference', b.transaction_reference,
      'voucher_code', b.applied_voucher_code,
      'discount_amount', b.discount_amount,
      'discount_percentage', b.discount_percentage,
      'discount_reason', b.discount_reason,
      'play_mode', b.play_mode,
      'room_price', b.room_price,
      'shift_id', b.shift_id,
      'created_at', b.created_at,
      'checked_in_at', b.checked_in_at,
      'cancellation_reason', b.cancellation_reason,
      'cancelled_by', b.cancelled_by,
      'cancelled_at', b.cancelled_at,
      'rejection_reason', NULL::text,
      'canteen_orders', (
        SELECT COALESCE(jsonb_agg(
          jsonb_build_object(
            'id', co.id,
            'items', co.items,
            'total_price', co.total_price,
            'note', co.note,
            'status', co.status,
            'created_at', co.created_at
          )
        ), '[]'::jsonb)
        FROM public.canteen_orders co
        WHERE co.booking_id = b.id
      ),
      'extras', (
        SELECT COALESCE(jsonb_agg(
          jsonb_build_object(
            'id', bi.id,
            'extra_id', bi.extra_id,
            'name', bi.name,
            'quantity', bi.quantity,
            'unit_price', bi.unit_price,
            'total_price', bi.total_price,
            'status', bi.status
          )
        ), '[]'::jsonb)
        FROM public.booking_items bi
        WHERE bi.booking_id = b.id
      )
    )
  ), '[]'::jsonb) INTO v_result
  FROM (
    SELECT bk.*
    FROM public.bookings bk
    LEFT JOIN public.profiles pr ON bk.user_id = pr.id
    LEFT JOIN public.rooms rm ON bk.room_id = rm.id
    WHERE (v_target_lounge IS NULL OR bk.lounge_id = v_target_lounge)
      AND (v_super IS TRUE OR bk.lounge_id = ANY(v_lounge_ids))
      AND (p_status IS NULL OR p_status = '' OR bk.status::text = p_status)
      AND (p_payment_status IS NULL OR p_payment_status = '' OR bk.payment_status = p_payment_status)
      AND (p_date IS NULL OR bk.date = p_date)
      AND (
        p_search IS NULL
        OR p_search = ''
        OR bk.id::text ILIKE '%' || p_search || '%'
        OR bk.user_name ILIKE '%' || p_search || '%'
        OR bk.user_phone ILIKE '%' || p_search || '%'
        OR pr.full_name ILIKE '%' || p_search || '%'
        OR pr.phone ILIKE '%' || p_search || '%'
        OR pr.email ILIKE '%' || p_search || '%'
        OR rm.name ILIKE '%' || p_search || '%'
      )
    ORDER BY bk.created_at DESC, bk.id
    LIMIT p_limit
    OFFSET p_offset
  ) b
  LEFT JOIN public.profiles p ON b.user_id = p.id
  LEFT JOIN public.rooms r ON b.room_id = r.id
  JOIN public.lounges l ON b.lounge_id = l.id;

  RETURN v_result;
END;
$function$;

CREATE OR REPLACE FUNCTION public.get_lounge_bookings_page(p_lounge_id uuid, p_page integer DEFAULT 1, p_page_size integer DEFAULT 20)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_page integer := GREATEST(COALESCE(p_page, 1), 1);
  v_page_size integer := LEAST(GREATEST(COALESCE(p_page_size, 20), 1), 100);
  v_offset integer;
  v_total_count integer;
  v_result jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF p_lounge_id IS NULL THEN
    RAISE EXCEPTION 'p_lounge_id cannot be NULL' USING ERRCODE = '22023';
  END IF;

  PERFORM private.assert_lounge_operator(p_lounge_id, true);

  v_offset := (v_page - 1) * v_page_size;

  SELECT count(*)
  INTO v_total_count
  FROM public.bookings
  WHERE lounge_id = p_lounge_id;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'total_count', v_total_count,
        'page', v_page,
        'page_size', v_page_size,
        'data', jsonb_build_object(
          'id', b.id,
          'out_booking_id', b.id,
          'user_id', b.user_id,
          'cash_warning', CASE WHEN b.payment_method='cash' AND b.user_id IS NOT NULL
            THEN (private.evaluate_player_cash_eligibility(b.user_id,b.lounge_id)->>'no_show_strikes_count')::int > 0
            ELSE false END,
          'lounge_id', b.lounge_id,
          'room_id', b.room_id,
          'user_name', COALESCE(b.user_name, p.full_name, 'Walk-in Customer'),
          'user_phone', COALESCE(b.user_phone, p.phone),
          'user_email', p.email,
          'room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
          'out_room_name', COALESCE(r.name_ar, r.name_en, r.name, 'Room'),
          'controllers_count', r.controllers_count,
          'screen_size', r.screen_size,
          'out_booking_date', b.date,
          'date', b.date,
          'out_start_time', COALESCE(b.start_time, b.start_at),
          'start_time', COALESCE(b.start_time, b.start_at),
          'out_end_time', COALESCE(b.end_time, b.end_at),
          'end_time', COALESCE(b.end_time, b.end_at),
          'duration_minutes', b.duration_minutes,
          'status', b.status,
          'out_booking_status', b.status,
          'confirmation_status', b.confirmation_status,
          'payment_status', b.payment_status,
          'out_payment_status', b.payment_status,
          'payment_method', b.payment_method,
          'out_payment_method', b.payment_method
        ) || jsonb_build_object(
          'total_price', b.total_price,
          'out_total_price', b.total_price,
          'addons_price', b.addons_price,
          'out_addons_price', b.addons_price,
          'credit_applied', COALESCE(b.credit_applied, 0),
          'deposit_required', COALESCE(b.deposit_required, false),
          'deposit_amount', COALESCE(b.deposit_amount, 0),
          'deposit_paid', COALESCE(b.deposit_paid, false),
          'deposit_forfeited', COALESCE(b.deposit_forfeited, false),
          'transaction_reference', b.transaction_reference,
          'voucher_discount', COALESCE(b.discount_amount, 0),
          'voucher_code', b.applied_voucher_code,
          'discount_amount', b.discount_amount,
          'discount_percentage', b.discount_percentage,
          'discount_reason', b.discount_reason,
          'play_mode', b.play_mode,
          'room_price', b.room_price,
          'shift_id', b.shift_id,
          'created_at', b.created_at,
          'checked_in_at', b.checked_in_at,
          'out_visit_number', b.visit_num,
          'visit_number', b.visit_num,
          'canteen_orders', (
            SELECT COALESCE(
              jsonb_agg(
                jsonb_build_object(
                  'id', co.id,
                  'items', co.items,
                  'total_price', co.total_price,
                  'status', co.status,
                  'created_at', co.created_at
                )
              ),
              '[]'::jsonb
            )
            FROM public.canteen_orders AS co
            WHERE co.booking_id = b.id
          ),
          'extras', (
            SELECT COALESCE(
              jsonb_agg(
                jsonb_build_object(
                  'id', bi.id,
                  'extra_id', bi.extra_id,
                  'name', bi.name,
                  'quantity', bi.quantity,
                  'unit_price', bi.unit_price,
                  'total_price', bi.total_price,
                  'status', bi.status
                )
              ),
              '[]'::jsonb
            )
            FROM public.booking_items AS bi
            WHERE bi.booking_id = b.id
          )
        )
      )
    ),
    '[]'::jsonb
  )
  INTO v_result
  FROM (
    SELECT
      bk.*,
      DENSE_RANK() OVER (
        PARTITION BY
          CASE
            WHEN bk.user_id IS NOT NULL AND btrim(bk.user_id::text) <> ''
              THEN bk.user_id::text
            WHEN bk.user_phone IS NOT NULL
              AND btrim(bk.user_phone) <> ''
              AND bk.user_phone <> 'null'
              AND bk.user_phone <> 'No Phone'
              THEN btrim(bk.user_phone)
            ELSE bk.id::text
          END
        ORDER BY bk.created_at ASC
      ) AS visit_num
    FROM public.bookings AS bk
    WHERE bk.lounge_id = p_lounge_id
    ORDER BY bk.created_at DESC
    LIMIT v_page_size
    OFFSET v_offset
  ) AS b
  LEFT JOIN public.profiles AS p ON b.user_id = p.id
  LEFT JOIN public.rooms AS r ON b.room_id = r.id;

  RETURN v_result;
END;
$function$;
