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
--   - A lounge with require_prepaid_first_time = true ALWAYS requires
--     prepayment: cash never unlocks there, regardless of the player's count.
--     This overlaps with allow_cash_payment = false (both gates fail closed).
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

-- ----------------------------------------------------------------------------
-- validate_booking_payment_policy
--
-- Built from the CURRENT definition (baseline + the 20261102162848 no-deposit
-- activity exemption on sender_wallet_phone) and adds only the Block 1
-- destination guard and the Block 2 cash-unlock rules. The Dec 15 activity
-- exemption is preserved verbatim.
-- ----------------------------------------------------------------------------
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
BEGIN
  SELECT
    COALESCE(l.allow_cash_payment, false),
    COALESCE(l.require_prepaid_first_time, false),
    (
      NULLIF(btrim(COALESCE(l.vodafone_cash_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(l.wallet_number, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(l.instapay_account, '')), '') IS NOT NULL
      OR NULLIF(btrim(COALESCE(l.instapay_handle, '')), '') IS NOT NULL
    )
    INTO v_allow_cash, v_require_prepaid_first_time, v_has_transfer_destination
  FROM public.lounges l
  WHERE l.id = NEW.lounge_id;

  IF NEW.payment_method = 'cash' AND COALESCE(v_allow_cash, false) = false THEN
    RAISE EXCEPTION 'CASH_PAYMENT_DISABLED'
      USING ERRCODE = 'P0001',
            DETAIL = 'الدفع نقداً غير متاح في هذه الصالة.';
  END IF;

  -- require_prepaid_first_time means this lounge always requires prepayment.
  -- Cash never unlocks here regardless of the player's completed count.
  IF NEW.payment_method = 'cash' AND v_require_prepaid_first_time THEN
    RAISE EXCEPTION 'CASH_REQUIRES_PREPAYMENT'
      USING ERRCODE = 'P0001',
            DETAIL = 'هذه الصالة تتطلب الدفع المسبق دائماً، ولا يتاح الدفع نقداً فيها.';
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

-- ----------------------------------------------------------------------------
-- quote_my_booking_checkout
--
-- Built from the CURRENT definition (20261101154501_activity_booking_price_contract)
-- and adds only the cash-unlock fields. The activity_checkout_quotes branch is
-- restored verbatim: create_my_booking_checkout requires activity_quote_id.
-- ----------------------------------------------------------------------------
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
  v_activity_quote_id uuid;
  v_lounge_id uuid;
  v_allow_cash boolean := false;
  v_require_prepaid boolean := false;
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

  -- Activity branch (restored verbatim from the current definition): persist the
  -- quoted price so create_my_booking_checkout can require activity_quote_id.
  IF EXISTS(SELECT 1 FROM jsonb_array_elements(p_room_requests) r WHERE NULLIF(r->>'activity_id','') IS NOT NULL) THEN
    INSERT INTO private.activity_checkout_quotes(user_id,hold_token,quote) VALUES(v_user_id,p_hold_token,v_quote) RETURNING id INTO v_activity_quote_id;
    v_quote := v_quote || jsonb_build_object('activity_quote_id',v_activity_quote_id);
  END IF;

  v_lounge_id := NULLIF(v_quote->>'lounge_id', '')::uuid;

  IF v_lounge_id IS NOT NULL THEN
    SELECT
      COALESCE(l.allow_cash_payment, false),
      COALESCE(l.require_prepaid_first_time, false)
    INTO v_allow_cash, v_require_prepaid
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
    AND NOT v_require_prepaid
    AND (v_completed_count >= v_cash_unlock_threshold);

  RETURN v_quote || jsonb_build_object(
    'allow_cash_payment', COALESCE(v_allow_cash, false),
    'require_prepaid_first_time', v_require_prepaid,
    'completed_bookings_at_lounge', v_completed_count,
    'cash_unlock_threshold', v_cash_unlock_threshold,
    'remaining_bookings_for_cash', v_remaining_for_cash,
    'cash_available', v_cash_available
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) TO authenticated, service_role;
