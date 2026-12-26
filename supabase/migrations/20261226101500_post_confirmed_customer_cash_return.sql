-- The cashier's explicit acknowledgment, never a customer screenshot, is
-- evidence of a cash return. Post it through both canonical refund RPCs
-- in the same transaction as the request and notification.
BEGIN;
CREATE OR REPLACE FUNCTION private.post_customer_cash_return()
RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $body$
DECLARE
  v_shift uuid;
  v_movement record;
  v_request jsonb;
  v_left bigint := round(OLD.amount * 100)::bigint;
  v_booking public.bookings%ROWTYPE;
BEGIN
  IF OLD.status <> 'pending_cashier_confirmation' OR OLD.refund_method <> 'cash_at_lounge'
     OR auth.uid() IS NULL OR NEW.resolved_by IS DISTINCT FROM auth.uid()
     OR OLD.amount <> round(OLD.amount,2) OR v_left <= 0 THEN
    RAISE EXCEPTION 'INVALID_CASH_RETURN' USING ERRCODE='42501';
  END IF;
  SELECT * INTO v_booking FROM public.bookings
    WHERE id=OLD.booking_id AND lounge_id=OLD.lounge_id AND user_id=OLD.user_id
      AND status='cancelled' FOR UPDATE;
  IF NOT FOUND OR (private.booking_financial_amounts(OLD.booking_id)->>'net_collected_minor')::bigint
     IS DISTINCT FROM v_left THEN
    RAISE EXCEPTION 'REFUND_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
  END IF;
  SELECT id INTO v_shift FROM public.shifts
    WHERE lounge_id=OLD.lounge_id AND cashier_id=auth.uid() AND status='open' AND closed_at IS NULL
    ORDER BY opened_at DESC LIMIT 1;
  IF v_shift IS NULL THEN
    RAISE EXCEPTION 'OWN_OPEN_SHIFT_REQUIRED' USING ERRCODE='55000';
  END IF;
  FOR v_movement IN
    SELECT m.id,m.amount_minor + coalesce((SELECT sum(r.amount_minor)
      FROM private.booking_money_movements r
      WHERE r.reversal_of=m.id AND r.movement_type='refund'),0) AS remaining
    FROM private.booking_money_movements m
    WHERE m.booking_id=OLD.booking_id AND m.lounge_id=OLD.lounge_id AND m.movement_type='collection'
    ORDER BY m.id FOR UPDATE OF m
  LOOP
    CONTINUE WHEN v_movement.remaining=0;
    IF v_movement.remaining<0 OR v_movement.remaining>v_left THEN
      RAISE EXCEPTION 'REFUND_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
    END IF;
    v_request := public.initiate_booking_refund(OLD.booking_id,v_movement.id,
      v_movement.remaining::bigint,'Customer cancellation '||OLD.id,gen_random_uuid(),false);
    PERFORM public.execute_booking_refund((v_request->>'refund_request_id')::uuid,
      'cash','Cashier confirmation '||OLD.id,gen_random_uuid(),v_shift);
    v_left := v_left-v_movement.remaining;
  END LOOP;
  IF v_left<>0 OR (private.booking_financial_amounts(OLD.booking_id)->>'net_collected_minor')::bigint
     IS DISTINCT FROM 0::bigint THEN
    RAISE EXCEPTION 'REFUND_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
  END IF;
  RETURN NEW;
END;
$body$;
REVOKE ALL ON FUNCTION private.post_customer_cash_return() FROM PUBLIC,anon,authenticated;
CREATE TRIGGER post_customer_cash_return BEFORE UPDATE OF status ON public.customer_refund_requests
  FOR EACH ROW WHEN (NEW.status='returned' AND OLD.status IS DISTINCT FROM NEW.status)
  EXECUTE FUNCTION private.post_customer_cash_return();
COMMIT;
