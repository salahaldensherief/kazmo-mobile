-- ============================================================================
-- Block 2: Cash unlocks per lounge after 3 completed bookings
--
-- Rule:
--   - Per player, per lounge.
--   - 3 completed bookings with distinct start times at the same lounge unlock
--     cash payment at that lounge.
--   - A different lounge starts at 0 (prepay required).
--   - Only status = 'completed' counts (never pending, upcoming, in_progress,
--     cancelled, rejected, expired).
--   - A lounge with allow_cash_payment = false never opens cash.
--   - Single server-side source of truth reused by validate_booking_payment_policy
--     and quote_my_booking_checkout.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.count_completed_lounge_bookings(
  p_user_id uuid,
  p_lounge_id uuid
)
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT CASE
    WHEN p_user_id IS NULL OR p_lounge_id IS NULL THEN 0
    ELSE COALESCE(
      (
        SELECT count(DISTINCT (b.date + COALESCE(b.start_time, b.start_at)))::integer
        FROM public.bookings b
        WHERE b.user_id = p_user_id
          AND b.lounge_id = p_lounge_id
          AND b.status = 'completed'::public.booking_status
      ),
      0
    )
  END;
$function$;

REVOKE ALL ON FUNCTION public.count_completed_lounge_bookings(uuid, uuid) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.count_completed_lounge_bookings(uuid, uuid) TO service_role;

CREATE OR REPLACE FUNCTION public.validate_booking_payment_policy()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
DECLARE
  v_cash_unlock_threshold CONSTANT integer := 3;
  v_allow_cash boolean;
  v_has_transfer_destination boolean;
  v_completed_count integer;
  v_remaining integer;
BEGIN
  SELECT
    allow_cash_payment,
    (
      NULLIF(btrim(COALESCE(vodafone_cash_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(wallet_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(instapay_account, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(instapay_handle, '')), '') IS NOT NULL
    )
    INTO v_allow_cash, v_has_transfer_destination
  FROM public.lounges
  WHERE id = NEW.lounge_id;

  IF NEW.payment_method = 'cash' AND COALESCE(v_allow_cash, false) = false THEN
    RAISE EXCEPTION 'CASH_PAYMENT_DISABLED'
      USING ERRCODE = 'P0001',
            DETAIL = 'الدفع نقداً غير متاح في هذه الصالة.';
  END IF;

  IF NEW.payment_method = 'cash' AND NEW.user_id IS NOT NULL THEN
    v_completed_count := public.count_completed_lounge_bookings(
      NEW.user_id,
      NEW.lounge_id
    );
    IF v_completed_count < v_cash_unlock_threshold THEN
      v_remaining := v_cash_unlock_threshold - v_completed_count;
      RAISE EXCEPTION 'CASH_REQUIRES_COMPLETED_BOOKINGS:%', v_remaining
        USING ERRCODE = 'P0001',
              DETAIL = format(
                'يتبقّى %s من الحجوزات المكتملة في هذه الصالة لتفعيل الدفع نقداً.',
                v_remaining
              );
    END IF;
  END IF;

  IF NEW.payment_method = 'manual_transfer'
     AND COALESCE(v_has_transfer_destination, false) = false THEN
    RAISE EXCEPTION 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED'
      USING ERRCODE = 'P0001',
            DETAIL = 'لم تُكمل الصالة إعداد بيانات الدفع بعد، ولا يمكنها استقبال التحويلات حالياً.';
  END IF;

  IF NEW.payment_method = 'manual_transfer'
     AND NULLIF(btrim(NEW.sender_wallet_phone), '') IS NULL THEN
    RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer';
  END IF;

  RETURN NEW;
END;
$function$;

CREATE OR REPLACE FUNCTION public.quote_my_booking_checkout(
  p_hold_token uuid,
  p_room_requests jsonb,
  p_extra_items jsonb DEFAULT '[]'::jsonb,
  p_voucher_code text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_cash_unlock_threshold CONSTANT integer := 3;
  v_user_id uuid := auth.uid();
  v_quote jsonb;
  v_lounge_id uuid;
  v_allow_cash boolean := false;
  v_completed_count integer := 0;
  v_remaining_for_cash integer := 3;
  v_cash_available boolean := false;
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

  v_lounge_id := NULLIF(v_quote->>'lounge_id', '')::uuid;

  IF v_lounge_id IS NOT NULL THEN
    SELECT COALESCE(l.allow_cash_payment, false)
    INTO v_allow_cash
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
    AND (v_completed_count >= v_cash_unlock_threshold);

  RETURN v_quote || jsonb_build_object(
    'allow_cash_payment', COALESCE(v_allow_cash, false),
    'completed_bookings_at_lounge', v_completed_count,
    'cash_unlock_threshold', v_cash_unlock_threshold,
    'remaining_bookings_for_cash', v_remaining_for_cash,
    'cash_available', v_cash_available
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) TO authenticated, service_role;
