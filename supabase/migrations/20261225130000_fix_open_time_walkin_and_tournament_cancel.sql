-- ============================================================================
-- Migration: 20261225130000_fix_open_time_walkin_and_tournament_cancel.sql
-- Fixes four production E2E defects discovered during extended cycles (C8-C12):
--   1. update_lounge_open_time_policy referenced non-existent lounges.updated_at.
--   2. validate_booking_payment_policy blocked walk-in / open-time cash sessions
--      (user_id IS NULL or is_open_time = true) with CASH_REQUIRES_PREPAYMENT.
--   3. enforce_cash_booking_approval overwrote staff-started open-time sessions
--      back to status = 'pending', preventing complete_booking_session.
--   4. tournament_participants_payment_status_check rejected 'refund_pending'
--      written by cancel_tournament for paid participants, and
--      private.booking_cancellation_events.user_id rejected cancelling walk-in
--      bookings where user_id IS NULL.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_lounge_open_time_policy(
  p_lounge_id uuid,
  p_enabled boolean,
  p_rounding_minutes integer DEFAULT 15,
  p_minimum_minutes integer DEFAULT 60,
  p_max_minutes integer DEFAULT 720
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_rounding integer := COALESCE(p_rounding_minutes, 15);
  v_minimum integer := COALESCE(p_minimum_minutes, 60);
  v_maximum integer := COALESCE(p_max_minutes, 720);
BEGIN
  IF auth.uid() IS NULL THEN RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000'; END IF;
  IF p_lounge_id IS NULL THEN RAISE EXCEPTION 'LOUNGE_ID_REQUIRED' USING ERRCODE = '22023'; END IF;
  IF NOT public.is_super_admin() AND NOT public.has_lounge_permission(p_lounge_id, 'lounges_manage_settings') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;
  IF v_rounding NOT IN (5, 10, 15, 30, 60) OR v_minimum < 15 OR v_minimum > 240 OR v_maximum < 60 OR v_maximum > 1440 OR v_maximum < v_minimum THEN
    RAISE EXCEPTION 'INVALID_OPEN_TIME_POLICY' USING ERRCODE = '22023';
  END IF;
  UPDATE public.lounges
  SET allow_open_time_sessions = COALESCE(p_enabled, false),
      open_time_rounding_minutes = v_rounding,
      open_time_minimum_minutes = v_minimum,
      open_time_max_minutes = v_maximum
  WHERE id = p_lounge_id AND COALESCE(status, 'approved') NOT IN ('deleted', 'rejected', 'suspended')
  RETURNING id INTO p_lounge_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'LOUNGE_NOT_FOUND' USING ERRCODE = 'P0002'; END IF;
  RETURN jsonb_build_object(
    'success', true,
    'lounge_id', p_lounge_id,
    'allow_open_time_sessions', COALESCE(p_enabled, false),
    'open_time_rounding_minutes', v_rounding,
    'open_time_minimum_minutes', v_minimum,
    'open_time_max_minutes', v_maximum
  );
END;
$function$;

CREATE OR REPLACE FUNCTION public.validate_booking_payment_policy()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_cash_unlock_threshold CONSTANT integer := 3;
  v_allow_cash boolean;
  v_require_prepaid_first_time boolean;
  v_has_transfer_destination boolean;
  v_completed_count integer;
  v_remaining integer;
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
    IF COALESCE(v_allow_cash, false) = false THEN
      RAISE EXCEPTION 'CASH_PAYMENT_DISABLED' USING ERRCODE = 'P0001', DETAIL = 'الدفع نقداً غير متاح في هذه الصالة.';
    END IF;
    IF v_require_prepaid_first_time THEN
      RAISE EXCEPTION 'CASH_REQUIRES_PREPAYMENT' USING ERRCODE = 'P0001', DETAIL = 'هذه الصالة تتطلب الدفع المسبق دائماً، ولا يتاح الدفع نقداً فيها.';
    END IF;
    v_completed_count := public.count_completed_lounge_bookings(NEW.user_id, NEW.lounge_id);
    IF v_completed_count < v_cash_unlock_threshold THEN
      v_remaining := v_cash_unlock_threshold - v_completed_count;
      RAISE EXCEPTION 'CASH_REQUIRES_COMPLETED_BOOKINGS:%', v_remaining USING ERRCODE = 'P0001',
        DETAIL = format('يتبقّى %s من الحجوزات المكتملة في هذه الصالة لتفعيل الدفع نقداً.', v_remaining);
    END IF;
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

CREATE OR REPLACE FUNCTION public.enforce_cash_booking_approval()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth'
AS $function$
DECLARE
  v_authorized boolean := false;
BEGIN
  IF TG_OP = 'INSERT' AND NEW.payment_method = 'cash'
     AND NOT (COALESCE(NEW.is_open_time, false) = true AND NEW.status = 'in_progress'::public.booking_status) THEN
    NEW.status := 'pending'::public.booking_status;
    NEW.payment_status := 'unpaid';
    RETURN NEW;
  END IF;

  IF TG_OP = 'UPDATE'
     AND (NEW.payment_method = 'cash' OR OLD.payment_method = 'cash')
     AND (
       NEW.payment_status = 'paid'
       OR NEW.status IN ('upcoming'::public.booking_status, 'in_progress'::public.booking_status, 'completed'::public.booking_status)
     )
     AND (
       OLD.payment_status IS DISTINCT FROM NEW.payment_status
       OR OLD.status IS DISTINCT FROM NEW.status
       OR OLD.payment_method IS DISTINCT FROM NEW.payment_method
     ) THEN
    SELECT EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = (SELECT auth.uid()) AND p.is_active = true
        AND (p.role = 'super_admin' OR (p.lounge_id = NEW.lounge_id AND p.role IN ('owner', 'manager', 'lounge_admin', 'admin', 'cashier')))
    ) OR EXISTS (
      SELECT 1 FROM public.lounge_staff ls
      WHERE ls.user_id = (SELECT auth.uid()) AND ls.lounge_id = NEW.lounge_id
    ) INTO v_authorized;

    IF NOT v_authorized AND current_user NOT IN ('postgres', 'service_role', 'supabase_admin') THEN
      RAISE EXCEPTION 'CASH_BOOKING_APPROVAL_REQUIRED' USING ERRCODE = '42501';
    END IF;
  END IF;
  RETURN NEW;
END;
$function$;

ALTER TABLE public.tournament_participants DROP CONSTRAINT IF EXISTS tournament_participants_payment_status_check;
ALTER TABLE public.tournament_participants
  ADD CONSTRAINT tournament_participants_payment_status_check
  CHECK (payment_status = ANY (ARRAY['unpaid'::text, 'pending'::text, 'paid'::text, 'refund_pending'::text, 'refunded'::text]));

ALTER TABLE private.booking_cancellation_events ALTER COLUMN user_id DROP NOT NULL;

-- 5. Update end_time on Open Time completion so cashier_capacity_period shrinks
-- from the 24h placeholder to the real elapsed window and releases the room immediately.
DO $patch$
DECLARE
  v_def text;
BEGIN
  SELECT pg_get_functiondef(p.oid) INTO v_def
  FROM pg_proc p
  WHERE p.pronamespace = 'public'::regnamespace
    AND p.proname = 'complete_booking_session';

  IF v_def IS NOT NULL AND position('open_time_closed_at = v_now,' IN v_def) > 0
     AND position('end_time = (GREATEST' IN v_def) = 0 THEN
    v_def := replace(
      v_def,
      $a$        open_time_closed_at = v_now,$a$,
      $b$        open_time_closed_at = v_now,
        end_time = (GREATEST((v_booking.date + v_booking.start_time) + interval '1 second', (v_now AT TIME ZONE 'Africa/Cairo')))::time,$b$
    );
    EXECUTE v_def;
  END IF;
END;
$patch$;
