BEGIN;
ALTER TABLE public.lounge_credit_ledger
  DROP CONSTRAINT lounge_credit_ledger_movement_type_check,
  DROP CONSTRAINT lounge_credit_traceable,
  ADD CONSTRAINT lounge_credit_traceable CHECK (
    (movement_type='credit_from_cancellation' AND refund_request_id IS NOT NULL AND delta_amount>0)
    OR (movement_type='debit_for_booking' AND booking_id IS NOT NULL AND delta_amount<0)
    OR (movement_type='booking_debit_reversal' AND booking_id IS NOT NULL AND refund_request_id IS NULL AND delta_amount>0)
  );
CREATE UNIQUE INDEX lounge_credit_one_reversal ON public.lounge_credit_ledger(booking_id)
  WHERE movement_type='booking_debit_reversal';
CREATE OR REPLACE FUNCTION public.cancel_my_booking(p_booking_id uuid, p_reason text DEFAULT 'player_cancelled'::text, p_refund_method text DEFAULT 'cash_at_lounge'::text)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_booking public.bookings%ROWTYPE;
  v_lounge_tz text;
  v_local_now timestamp without time zone;
  v_booking_start timestamp without time zone;
  v_paid_amount numeric := 0;
  v_method text := COALESCE(NULLIF(pg_catalog.btrim(p_refund_method), ''), 'cash_at_lounge');
  v_refund_id uuid;
  v_refund_status text;
  v_prev_balance numeric := 0;
  v_new_balance numeric := 0;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF v_method NOT IN ('lounge_credit', 'cash_at_lounge') THEN
    RAISE EXCEPTION 'INVALID_REFUND_METHOD' USING ERRCODE = '22023';
  END IF;

  SELECT b.*
  INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Booking not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_booking.user_id IS DISTINCT FROM v_user_id THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  -- Player may cancel at any point before start, including pending review.
  IF v_booking.status NOT IN (
    'pending'::public.booking_status,
    'upcoming'::public.booking_status
  ) THEN
    RAISE EXCEPTION 'Booking cannot be cancelled in its current status'
      USING ERRCODE = '55000';
  END IF;

  SELECT COALESCE(NULLIF(pg_catalog.btrim(l.timezone), ''), 'Africa/Cairo')
  INTO v_lounge_tz
  FROM public.lounges l
  WHERE l.id = v_booking.lounge_id;

  v_local_now := now() AT TIME ZONE COALESCE(v_lounge_tz, 'Africa/Cairo');
  IF v_booking.date IS NOT NULL AND COALESCE(v_booking.start_time, v_booking.start_at) IS NOT NULL THEN
    v_booking_start := v_booking.date + COALESCE(v_booking.start_time, v_booking.start_at);
    IF v_booking_start <= v_local_now THEN
      RAISE EXCEPTION 'BOOKING_ALREADY_STARTED' USING ERRCODE = '55000';
    END IF;
  END IF;

  -- A checkout debit is not cash. Restore it independently of transfer returns.
  v_paid_amount := (private.booking_financial_amounts(p_booking_id)->>'net_collected_minor')::numeric / 100;
  IF v_paid_amount IS NULL THEN
    IF v_booking.payment_status::text IN ('paid','partial','partially_paid') OR v_booking.deposit_paid
       OR EXISTS (SELECT FROM public.payments WHERE booking_id=p_booking_id AND status='completed')
       OR EXISTS (SELECT FROM private.booking_money_movements WHERE booking_id=p_booking_id)
       OR EXISTS (SELECT FROM public.shift_payments WHERE booking_id=p_booking_id) THEN
      RAISE EXCEPTION 'REFUND_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
    END IF;
    v_paid_amount := 0;
  END IF;
  IF v_paid_amount > greatest(0,v_booking.total_price-v_booking.credit_applied) THEN
    RAISE EXCEPTION 'REFUND_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
  END IF;
  IF v_booking.credit_applied > 0 THEN
    PERFORM pg_advisory_xact_lock(hashtextextended(v_user_id::text || ':' || v_booking.lounge_id::text,0));
    IF (SELECT -sum(delta_amount) FROM public.lounge_credit_ledger
        WHERE booking_id=p_booking_id AND user_id=v_user_id AND lounge_id=v_booking.lounge_id
          AND movement_type='debit_for_booking') IS DISTINCT FROM v_booking.credit_applied THEN
      RAISE EXCEPTION 'CREDIT_RECONCILIATION_REQUIRED' USING ERRCODE='55000';
    END IF;
    SELECT coalesce(sum(delta_amount),0) + v_booking.credit_applied INTO v_new_balance
    FROM public.lounge_credit_ledger WHERE user_id=v_user_id AND lounge_id=v_booking.lounge_id;
    INSERT INTO public.lounge_credit_ledger(user_id,lounge_id,booking_id,movement_type,delta_amount,balance_after)
    VALUES(v_user_id,v_booking.lounge_id,p_booking_id,'booking_debit_reversal',v_booking.credit_applied,v_new_balance);
  END IF;

  UPDATE public.bookings
  SET
    status = 'cancelled'::public.booking_status,
    cancellation_reason = COALESCE(NULLIF(pg_catalog.btrim(p_reason), ''), 'player_cancelled'),
    cancelled_at = now(),
    cancelled_by = v_user_id,
    updated_at = now()
  WHERE id = p_booking_id;

  -- Room release is handled by trg_sync_room_status_on_booking_end (it releases
  -- an occupied room on cancelled/no_show). rooms.status has no 'reserved' value
  -- (available/maintenance/occupied/deleted), so no direct room write here.

  IF v_paid_amount > 0 THEN
    IF v_method = 'lounge_credit' THEN
      v_refund_status := 'settled_by_credit';
      INSERT INTO public.customer_refund_requests (
        booking_id, user_id, lounge_id, amount, refund_method, reason,
        status, resolved_by, resolved_at
      ) VALUES (
        p_booking_id, v_user_id, v_booking.lounge_id, v_paid_amount,
        'lounge_credit', 'player_cancelled', 'settled_by_credit',
        v_user_id, now()
      )
      RETURNING id INTO v_refund_id;

      PERFORM pg_advisory_xact_lock(
        hashtextextended(v_user_id::text || ':' || v_booking.lounge_id::text, 0)
      );
      SELECT coalesce(sum(delta_amount),0) INTO v_prev_balance FROM public.lounge_credit_ledger
      WHERE user_id=v_user_id AND lounge_id=v_booking.lounge_id;
      v_new_balance := ROUND(v_prev_balance + v_paid_amount, 2);

      INSERT INTO public.lounge_credit_ledger (
        user_id, lounge_id, booking_id, refund_request_id,
        movement_type, delta_amount, balance_after
      ) VALUES (
        v_user_id, v_booking.lounge_id, p_booking_id, v_refund_id,
        'credit_from_cancellation', v_paid_amount, v_new_balance
      );
    ELSE
      v_refund_status := 'pending_cashier_confirmation';
      INSERT INTO public.customer_refund_requests (
        booking_id, user_id, lounge_id, amount, refund_method, reason, status
      ) VALUES (
        p_booking_id, v_user_id, v_booking.lounge_id, v_paid_amount,
        'cash_at_lounge', 'player_cancelled', 'pending_cashier_confirmation'
      )
      RETURNING id INTO v_refund_id;
    END IF;
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'booking_id', p_booking_id,
    'status', 'cancelled',
    'refund_amount', v_paid_amount,
    'refund_method', CASE WHEN v_paid_amount > 0 THEN v_method ELSE NULL END,
    'refund_request_id', v_refund_id,
    'refund_status', v_refund_status,
    'credit_restored', v_booking.credit_applied,
    'credit_balance_after', CASE WHEN v_booking.credit_applied > 0 OR v_method = 'lounge_credit' AND v_paid_amount > 0 THEN v_new_balance ELSE NULL END,
    'message_ar', CASE
      WHEN v_paid_amount <= 0 THEN 'تم إلغاء الحجز بنجاح.'
      WHEN v_method = 'lounge_credit' THEN 'تم إلغاء الحجز وإضافة كامل المبلغ المدفوع كرصيد لك في هذه الصالة لاستخدامه في حجزك القادم.'
      ELSE 'تم إلغاء الحجز وتسجيل طلب استرداد كامل المبلغ المدفوع من الصالة نقداً عند الكاونتر.'
    END
  );
END;
$function$;
COMMIT;
