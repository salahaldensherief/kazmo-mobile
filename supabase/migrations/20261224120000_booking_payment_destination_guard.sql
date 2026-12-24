-- ============================================================================
-- Block 1: Booking transfer destination guard (no platform fallback)
--
-- Rule:
--   A lounge booking's transfer destination must be the lounge's own wallet or
--   InstaPay account. When a lounge has neither configured:
--     1. get_booking_payment_destination returns an explicit
--        LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED result (can_pay = false).
--     2. validate_booking_payment_policy rejects manual_transfer bookings with
--        typed error code LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_booking_payment_destination(p_booking_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
  v_lounge public.lounges%ROWTYPE;
  v_has_open_shift boolean;
  v_has_transfer_destination boolean;
  v_amount_due numeric;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  SELECT b.* INTO v_booking FROM public.bookings b WHERE b.id = p_booking_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Booking not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_booking.user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'billing_checkout') THEN
    RAISE EXCEPTION 'Not authorized to view payment details for this booking' USING ERRCODE = '42501';
  END IF;

  SELECT l.* INTO v_lounge FROM public.lounges l WHERE l.id = v_booking.lounge_id;

  SELECT EXISTS (
    SELECT 1 FROM public.shifts s
    WHERE s.lounge_id = v_booking.lounge_id
      AND s.status = 'open'
      AND s.closed_at IS NULL
  ) INTO v_has_open_shift;

  IF v_booking.confirmation_status = 'pending_confirmation' OR v_has_open_shift IS FALSE THEN
    RETURN jsonb_build_object(
      'can_pay', false,
      'booking_id', p_booking_id,
      'confirmation_status', v_booking.confirmation_status,
      'has_open_shift', v_has_open_shift,
      'reason', 'SHIFT_NOT_OPEN_OR_NOT_CONFIRMED',
      'message_ar', 'لا يمكن تحويل الأموال أو إرسال الإيصال قبل فتح الشيفت وتأكيد الصالة للحجز',
      'message_en', 'Payment destination is withheld until the lounge opens a shift and confirms your booking request.'
    );
  END IF;

  IF v_booking.deposit_required AND v_booking.deposit_paid THEN
    RETURN jsonb_build_object(
      'can_pay', false,
      'booking_id', p_booking_id,
      'lounge_id', v_lounge.id,
      'deposit_required', true,
      'deposit_paid', true,
      'reason', 'DEPOSIT_ALREADY_COLLECTED_USE_CANONICAL_SETTLEMENT',
      'message_ar', 'تم تسجيل العربون. المبلغ النهائي يتحدد بعد انتهاء اللعب وتسوية الطلبات.',
      'message_en', 'The deposit is recorded. The final amount is determined after play and order settlement.'
    );
  END IF;

  v_has_transfer_destination :=
    NULLIF(pg_catalog.btrim(COALESCE(v_lounge.vodafone_cash_number, '')), '') IS NOT NULL
    OR NULLIF(pg_catalog.btrim(COALESCE(v_lounge.wallet_number, '')), '') IS NOT NULL
    OR NULLIF(pg_catalog.btrim(COALESCE(v_lounge.instapay_account, '')), '') IS NOT NULL
    OR NULLIF(pg_catalog.btrim(COALESCE(v_lounge.instapay_handle, '')), '') IS NOT NULL;

  IF NOT v_has_transfer_destination THEN
    RETURN jsonb_build_object(
      'can_pay', false,
      'booking_id', p_booking_id,
      'lounge_id', v_lounge.id,
      'lounge_name', v_lounge.name,
      'confirmation_status', v_booking.confirmation_status,
      'has_open_shift', true,
      'has_payment_destination', false,
      'reason', 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED',
      'error_code', 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED',
      'message_ar', 'لم تُكمل الصالة إعداد بيانات الدفع بعد، ولا يمكنها استقبال التحويلات حالياً.'
    );
  END IF;

  IF v_booking.deposit_required THEN
    v_amount_due := v_booking.deposit_amount;
  ELSE
    v_amount_due := GREATEST(0, v_booking.total_price);
  END IF;

  RETURN jsonb_build_object(
    'can_pay', true,
    'booking_id', p_booking_id,
    'lounge_id', v_lounge.id,
    'lounge_name', v_lounge.name,
    'confirmation_status', v_booking.confirmation_status,
    'has_open_shift', true,
    'has_payment_destination', true,
    'amount_due', v_amount_due,
    'deposit_required', v_booking.deposit_required,
    'instapay_account', v_lounge.instapay_account,
    'instapay_handle', v_lounge.instapay_handle,
    'vodafone_cash_number', v_lounge.vodafone_cash_number,
    'wallet_number', v_lounge.wallet_number
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.get_booking_payment_destination(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_booking_payment_destination(uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.validate_booking_payment_policy()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_allow_cash boolean;
  v_require_first_prepaid boolean;
  v_has_transfer_destination boolean;
BEGIN
  SELECT
    allow_cash_payment,
    require_prepaid_first_time,
    (
      NULLIF(btrim(COALESCE(vodafone_cash_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(wallet_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(instapay_account, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(instapay_handle, '')), '') IS NOT NULL
    )
    INTO v_allow_cash, v_require_first_prepaid, v_has_transfer_destination
  FROM public.lounges
  WHERE id = NEW.lounge_id;

  IF NEW.payment_method = 'cash' AND COALESCE(v_allow_cash, false) = false THEN
    RAISE EXCEPTION 'Cash payment is disabled for this lounge';
  END IF;

  IF NEW.payment_method = 'cash'
     AND COALESCE(v_require_first_prepaid, true)
     AND NEW.is_first_booking THEN
    RAISE EXCEPTION 'First booking must use manual_transfer payment';
  END IF;

  IF NEW.payment_method = 'manual_transfer'
     AND COALESCE(v_has_transfer_destination, false) = false THEN
    RAISE EXCEPTION 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED'
      USING ERRCODE = 'P0001',
            DETAIL = 'لم تُكمل الصالة إعداد بيانات الدفع بعد، ولا يمكنها استقبال التحويلات حالياً.';
  END IF;

  IF NEW.payment_method = 'manual_transfer'
     AND NULLIF(btrim(NEW.sender_wallet_phone), '') IS NULL
     AND NOT (NEW.selected_activity_id IS NOT NULL AND (
       (TG_OP = 'INSERT' AND EXISTS(SELECT 1 FROM public.lounges l WHERE l.id = NEW.lounge_id
         AND l.require_deposit_for_future IS FALSE
         AND (l.require_prepaid_first_time IS FALSE OR NOT NEW.is_first_booking)))
       OR (TG_OP = 'UPDATE' AND OLD.deposit_required IS FALSE
         AND OLD.pricing_snapshot->'reservation_deposit_policy'->>'required' = 'false'))) THEN
    RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer';
  END IF;

  RETURN NEW;
END;
$function$;
