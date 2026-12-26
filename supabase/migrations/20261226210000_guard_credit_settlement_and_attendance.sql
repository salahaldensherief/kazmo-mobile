-- Forward only on the canonical movement schema. Stop on incompatible RPCs
-- instead of replacing a branch's authorization, receipt or payout rules.
BEGIN;
SET LOCAL lock_timeout = '5s';

CREATE FUNCTION private.booking_tender_total(b public.bookings)
RETURNS numeric LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path = ''
AS $$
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
END $$;
REVOKE ALL ON FUNCTION private.booking_tender_total(public.bookings) FROM PUBLIC,anon,authenticated;

-- Match exactly one reviewed fragment. CREATE OR REPLACE keeps the original
-- owner, grants, SECURITY mode and search path. Never silently skip drift.
CREATE FUNCTION pg_temp.patch_kazmo_rpc(fn regprocedure, original text, replacement text)
RETURNS void LANGUAGE plpgsql SET search_path = '' AS $$
DECLARE src text := pg_catalog.pg_get_functiondef(fn);
BEGIN
  IF src IS NULL OR array_length(string_to_array(src, original),1) <> 2 THEN
    RAISE EXCEPTION 'Unexpected definition of % at %',fn,original;
  END IF;
  EXECUTE replace(src,original,replacement);
END $$;

DO $patch$
DECLARE
  writer regprocedure := 'private.apply_partial_cash_collection_with_movement(uuid,uuid,numeric,uuid)';
  deposit regprocedure := 'public.verify_booking_deposit_transfer(uuid,uuid,uuid,text,text)';
  reader regprocedure;
BEGIN
  PERFORM pg_temp.patch_kazmo_rpc('public.checkout_booking_cash_atomic(uuid,uuid,numeric,uuid,numeric,numeric,text)',
    '(v_booking.total_price-v_paid)*100','(private.booking_tender_total(v_booking)-v_paid)*100');
  PERFORM pg_temp.patch_kazmo_rpc(writer,'v_amount > v_booking.total_price - v_paid',
    'v_amount > private.booking_tender_total(v_booking) - v_paid');
  PERFORM pg_temp.patch_kazmo_rpc(writer,'v_paid + v_amount = total_price',
    'v_paid + v_amount = private.booking_tender_total(v_booking)');
  PERFORM pg_temp.patch_kazmo_rpc(writer,'v_booking.total_price - v_paid - v_amount',
    'private.booking_tender_total(v_booking) - v_paid - v_amount');
  PERFORM pg_temp.patch_kazmo_rpc(writer,'v_paid + v_amount = v_booking.total_price',
    'v_paid + v_amount = private.booking_tender_total(v_booking)');
  PERFORM pg_temp.patch_kazmo_rpc('public.verify_booking_no_deposit_transfer(uuid,uuid,uuid,text,bigint)',
    'amount:=b.total_price;', 'amount:=private.booking_tender_total(b);');
  PERFORM pg_temp.patch_kazmo_rpc(deposit,'v_amount := v_booking.deposit_amount;',
    $body$v_amount := v_booking.deposit_amount;
    IF v_amount > private.booking_tender_total(v_booking) THEN
      RAISE EXCEPTION 'DEPOSIT_EXCEEDS_NET_TOTAL' USING ERRCODE='22023';
    END IF;$body$);
  PERFORM pg_temp.patch_kazmo_rpc(deposit,$old$payment_status = 'partial',$old$,
    $body$status = 'upcoming',
      payment_status = CASE WHEN v_amount=private.booking_tender_total(v_booking)
                            THEN 'paid' ELSE 'partial' END,$body$);

  PERFORM pg_temp.patch_kazmo_rpc('private.booking_financial_amounts(uuid)',
    'round(v_b.total_price * 100)', 'round(private.booking_tender_total(v_b) * 100)');
  FOREACH reader IN ARRAY ARRAY[
    'public.get_all_bookings_admin(uuid,text,integer,integer,text,text,date)'::regprocedure,
    'public.get_lounge_bookings_page(uuid,integer,integer)'::regprocedure,
    'public.get_live_bookings_with_items(uuid)'::regprocedure
  ] LOOP
    IF position('private.booking_financial_amounts(b.id)' in pg_get_functiondef(reader))=0 THEN
      PERFORM pg_temp.patch_kazmo_rpc(reader,$old$'pricing_snapshot',b.pricing_snapshot) || jsonb_build_object($old$,
        $body$'pricing_snapshot',b.pricing_snapshot) || private.booking_financial_amounts(b.id) || jsonb_build_object($body$);
    END IF;
    PERFORM pg_temp.patch_kazmo_rpc(reader,$old$'total_price', b.total_price,$old$,
      $body$'credit_applied', b.credit_applied, 'total_price', b.total_price,$body$);
  END LOOP;
END $patch$;

DO $patch$
DECLARE
  fn regprocedure;
  target text;
BEGIN
  PERFORM pg_temp.patch_kazmo_rpc('public.record_booking_no_show(uuid,text)',
    'IF v_booking.checked_in_at IS NOT NULL',
    $body$IF NOT EXISTS (
      SELECT 1 FROM public.lounges l WHERE l.id=v_booking.lounge_id
        AND (v_booking.date + v_booking.start_time) +
            make_interval(mins => coalesce(l.no_show_grace_minutes,15))
            <= (statement_timestamp() AT TIME ZONE coalesce(nullif(btrim(l.timezone),''),'Africa/Cairo'))
    ) THEN
      RAISE EXCEPTION 'NO_SHOW_GRACE_NOT_ELAPSED' USING ERRCODE='55000';
    END IF;
    IF v_booking.checked_in_at IS NOT NULL$body$);

  FOREACH fn IN ARRAY ARRAY[
    'public.create_tournament(uuid,uuid,text,text,text,integer,integer,numeric,timestamptz,timestamptz,integer,timestamptz,timestamptz,timestamptz)'::regprocedure,
    'public.cancel_tournament(uuid,text)'::regprocedure
  ] LOOP
    target := CASE WHEN fn='public.cancel_tournament(uuid,text)'::regprocedure THEN 'v.lounge_id' ELSE 'p_lounge_id' END;
    PERFORM pg_temp.patch_kazmo_rpc(fn,
      format('IF NOT (is_super_admin() OR private.can_operate_playspot_lounge(%s) OR is_lounge_member_or_admin(%s)) THEN',target,target),
      format($body$IF coalesce(private.permission_role(auth.uid(),%s),'') NOT IN ('super_admin','owner','manager') THEN$body$,target));
  END LOOP;
  fn := 'public.cancel_tournament(uuid,text)';
  IF position($old$THEN 'refund_pending' ELSE payment_status END$old$ in pg_get_functiondef(fn))=0 THEN
    PERFORM pg_temp.patch_kazmo_rpc(fn,$old$THEN 'refund_pending' ELSE 'cancelled' END$old$,
      $body$THEN 'refund_pending' ELSE payment_status END$body$);
  END IF;
END $patch$;
-- A versioned entry point lets clients fail closed against an old server.
-- Keep receipt fingerprints, locking and actor checks in the canonical RPC.
CREATE FUNCTION public.checkout_booking_cash_credit_v1(
  p_booking_id uuid, p_shift_id uuid, p_amount_minor numeric, p_operation_id uuid,
  p_discount_amount numeric DEFAULT 0, p_discount_percentage numeric DEFAULT 0,
  p_discount_reason text DEFAULT NULL
) RETURNS jsonb LANGUAGE sql SECURITY INVOKER SET search_path = ''
AS $$
  SELECT public.checkout_booking_cash_atomic(p_booking_id,p_shift_id,p_amount_minor,
    p_operation_id,p_discount_amount,p_discount_percentage,p_discount_reason);
$$;
REVOKE ALL ON FUNCTION public.checkout_booking_cash_credit_v1(uuid,uuid,numeric,uuid,numeric,numeric,text) FROM PUBLIC,anon;
GRANT EXECUTE ON FUNCTION public.checkout_booking_cash_credit_v1(uuid,uuid,numeric,uuid,numeric,numeric,text) TO authenticated;

DROP FUNCTION pg_temp.patch_kazmo_rpc(regprocedure,text,text);
COMMIT;
