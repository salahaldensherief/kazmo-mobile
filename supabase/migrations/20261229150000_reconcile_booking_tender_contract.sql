-- Run before restore_live_booking_contract on the reviewed December 29 branch.
-- Never replay the older settlement batch or reconstruct historical receipts.
DO $repair$
DECLARE
  cash regprocedure := 'public.checkout_booking_cash_atomic(uuid,uuid,numeric,uuid,numeric,numeric,text)';
  writer regprocedure := 'private.apply_partial_cash_collection_with_movement(uuid,uuid,numeric,uuid)';
  deposit regprocedure := 'public.verify_booking_deposit_transfer(uuid,uuid,uuid,text,text)';
  src text;
BEGIN
  IF to_regprocedure('private.booking_tender_total(public.bookings)') IS NOT NULL
     OR to_regprocedure('private.booking_financial_amounts(uuid)') IS NOT NULL THEN
    IF to_regprocedure('private.booking_tender_total(public.bookings)') IS NOT NULL
       AND to_regprocedure('private.booking_financial_amounts(uuid)') IS NOT NULL
       AND (SELECT count(*) FROM pg_proc WHERE oid IN (cash,writer,deposit)
            AND position('private.booking_tender_total(' in prosrc)>0) = 3 THEN
      RETURN;
    END IF;
    RAISE EXCEPTION 'Partial tender contract requires review';
  END IF;
  -- Refuse to overwrite unrelated or newer RPC behavior.
  IF EXISTS (
    SELECT FROM pg_proc p WHERE p.oid IN (cash,writer,deposit)
    AND md5(replace(p.prosrc,chr(13),'')) <> CASE p.oid
      WHEN cash THEN '3130c22d8cfc076820275ec87b67faeb'
      WHEN writer THEN '1b6b8fce91ce5c10fbd59c28adbf5c45'
      WHEN deposit THEN 'f28b2ee823094c284c797b804c0a3d75'
    END
  ) THEN RAISE EXCEPTION 'Unexpected cash or deposit RPC definition'; END IF;

  PERFORM d.delta_amount, d.movement_type FROM public.lounge_credit_ledger d WHERE false;
  PERFORM m.amount_minor, m.movement_type FROM private.booking_money_movements m WHERE false;

CREATE FUNCTION private.booking_tender_total(b public.bookings)
 RETURNS numeric
 LANGUAGE plpgsql
 STABLE
 SET search_path TO ''
AS $function$
DECLARE credit numeric := coalesce(b.credit_applied,0);
BEGIN
  IF credit < 0 OR credit > b.total_price OR credit <> round(credit,2)
     OR credit::text IN ('NaN','Infinity','-Infinity') THEN
    RAISE EXCEPTION 'INVALID_BOOKING_CREDIT' USING ERRCODE='23514';
  END IF;
  IF credit > 0 AND NOT EXISTS (
    SELECT 1 FROM public.lounge_credit_ledger d
    WHERE d.booking_id=b.id AND d.lounge_id=b.lounge_id AND d.user_id=b.user_id
      AND d.movement_type='debit_for_booking' AND d.delta_amount = -credit
  ) THEN
    RAISE EXCEPTION 'BOOKING_CREDIT_NOT_RECONCILED' USING ERRCODE='55000';
  END IF;
  RETURN b.total_price-credit;
END $function$;

CREATE FUNCTION private.booking_financial_amounts(p_booking_id uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_b public.bookings%ROWTYPE;
  v_p public.payments%ROWTYPE;
  v_mov_count bigint := 0;
  v_gross_minor bigint := 0;
  v_refunded_minor bigint := 0;
  v_net_minor bigint := 0;
  v_shift_cash_minor bigint := 0;
  v_total_minor bigint := 0;
  v_confirmed boolean := false;
  v_collected_minor bigint := NULL;
  v_due_minor bigint := NULL;
BEGIN
  SELECT * INTO v_b FROM public.bookings WHERE id = p_booking_id;
  IF NOT FOUND THEN
    RETURN jsonb_build_object(
      'financial_amounts_confirmed', false,
      'net_collected_minor', NULL,
      'gross_collected_minor', NULL,
      'total_refunded_minor', NULL,
      'balance_due_minor', NULL
    );
  END IF;

  SELECT * INTO v_p FROM public.payments WHERE booking_id = v_b.id;

  SELECT
    count(*) FILTER (WHERE m.movement_type = 'collection'),
    COALESCE(sum(m.amount_minor) FILTER (WHERE m.movement_type = 'collection'), 0),
    COALESCE(-sum(m.amount_minor) FILTER (WHERE m.movement_type = 'refund'), 0),
    COALESCE(sum(m.amount_minor), 0)
  INTO v_mov_count, v_gross_minor, v_refunded_minor, v_net_minor
  FROM private.booking_money_movements m
  WHERE m.booking_id = v_b.id;

  IF v_mov_count > 0 THEN
    IF v_p.id IS NOT NULL
      AND v_p.lounge_id IS NOT DISTINCT FROM v_b.lounge_id
      AND v_p.status IN ('completed', 'refunded')
      AND v_p.amount IS NOT NULL AND v_p.amount >= 0
      AND v_p.amount = round(v_p.amount, 2)
      AND round(v_p.amount * 100)::bigint = v_net_minor
      AND v_net_minor >= 0
      AND ((v_p.status = 'refunded' AND v_net_minor = 0)
        OR (v_p.status = 'completed' AND (v_net_minor > 0 OR v_gross_minor = 0)))
    THEN
      v_confirmed := true;
      v_collected_minor := v_net_minor;
    END IF;
  ELSIF v_p.id IS NOT NULL THEN
    SELECT COALESCE(round(sum(sp.amount) * 100)::bigint, 0)
    INTO v_shift_cash_minor
    FROM public.shift_payments sp
    WHERE sp.booking_id = v_b.id
      AND sp.lounge_id = v_b.lounge_id
      AND sp.payment_method = 'cash';

    IF v_p.status = 'completed'
      AND v_p.lounge_id IS NOT DISTINCT FROM v_b.lounge_id
      AND v_p.amount IS NOT NULL AND v_p.amount >= 0
      AND v_p.amount = round(v_p.amount, 2)
      AND (v_p.payment_method IS DISTINCT FROM 'cash' OR round(v_p.amount * 100)::bigint = v_shift_cash_minor)
    THEN
      v_confirmed := true;
      v_gross_minor := round(v_p.amount * 100)::bigint;
      v_refunded_minor := 0;
      v_collected_minor := v_gross_minor;
    END IF;
  ELSE
    SELECT COALESCE(round(sum(sp.amount) * 100)::bigint, 0)
    INTO v_shift_cash_minor
    FROM public.shift_payments sp
    WHERE sp.booking_id = v_b.id
      AND sp.lounge_id = v_b.lounge_id;

    IF v_b.payment_status = 'unpaid'
      AND v_shift_cash_minor = 0
      AND NOT COALESCE(v_b.deposit_paid, false)
    THEN
      v_confirmed := true;
      v_gross_minor := 0;
      v_refunded_minor := 0;
      v_collected_minor := 0;
    END IF;
  END IF;

  IF v_confirmed THEN
    IF v_b.is_open_time IS TRUE AND v_b.status::text = 'in_progress' THEN
      v_due_minor := NULL;
    ELSIF v_b.status::text IN ('cancelled', 'rejected') OR v_b.payment_status = 'refunded' THEN
      v_due_minor := 0;
    ELSIF v_b.total_price IS NOT NULL
      AND v_b.total_price >= 0
      AND v_b.total_price::text NOT IN ('NaN', 'Infinity', '-Infinity')
    THEN
      v_total_minor := round(private.booking_tender_total(v_b) * 100)::bigint;
      v_due_minor := GREATEST(v_total_minor - v_collected_minor, 0);
    END IF;
  ELSE
    v_gross_minor := NULL;
    v_refunded_minor := NULL;
    v_collected_minor := NULL;
    v_due_minor := NULL;
  END IF;

  RETURN jsonb_build_object(
    'financial_amounts_confirmed', v_confirmed,
    'net_collected_minor', v_collected_minor,
    'gross_collected_minor', v_gross_minor,
    'total_refunded_minor', v_refunded_minor,
    'balance_due_minor', v_due_minor
  );
END;
$function$;

  REVOKE ALL ON FUNCTION private.booking_tender_total(public.bookings),
    private.booking_financial_amounts(uuid) FROM PUBLIC, anon, authenticated;

  src := pg_get_functiondef(cash);
  EXECUTE replace(src, '(v_booking.total_price-v_paid)*100',
                       '(private.booking_tender_total(v_booking)-v_paid)*100');

  src := pg_get_functiondef(writer);
  src := replace(src,'v_amount>v_booking.total_price-v_paid',
                     'v_amount>private.booking_tender_total(v_booking)-v_paid');
  src := replace(src,'v_paid+v_amount=total_price',
                     'v_paid+v_amount=private.booking_tender_total(v_booking)');
  src := replace(src,'v_booking.total_price-v_paid-v_amount',
                     'private.booking_tender_total(v_booking)-v_paid-v_amount');
  EXECUTE replace(src,'v_paid+v_amount=v_booking.total_price',
                      'v_paid+v_amount=private.booking_tender_total(v_booking)');

  src := pg_get_functiondef(deposit);
  src := replace(src,'v_amount := v_booking.deposit_amount;',
    $body$v_amount := v_booking.deposit_amount;
  IF v_amount > private.booking_tender_total(v_booking) THEN
    RAISE EXCEPTION 'DEPOSIT_EXCEEDS_NET_TOTAL' USING ERRCODE='22023';
  END IF;$body$);
  EXECUTE replace(src,$old$deposit_paid=true,payment_status='partial'$old$,
    $body$deposit_paid=true,status='upcoming',
    payment_status=CASE WHEN v_amount=private.booking_tender_total(v_booking)
      THEN 'paid' ELSE 'partial' END$body$);

  IF EXISTS (
    SELECT FROM pg_proc p WHERE p.oid IN (cash,writer,deposit)
    AND regexp_count(p.prosrc,'private[.]booking_tender_total[(]') <>
        CASE p.oid WHEN cash THEN 1 WHEN writer THEN 4 WHEN deposit THEN 2 END
  ) THEN RAISE EXCEPTION 'Incomplete tender update'; END IF;
END;
$repair$;
