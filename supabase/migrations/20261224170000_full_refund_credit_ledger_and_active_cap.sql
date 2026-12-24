-- ============================================================================
-- Block 6: Full refund on cancellation, per-lounge credit ledger, cashier
--          refund confirmation loop, and 2-active-bookings cap
--
-- Rules:
--   1. Cancelling any booking before start returns the full prepaid amount
--      (deposit or full total). Zero cancellation fee, zero penalty, ever.
--      Pending-review bookings may also be cancelled before start.
--   2. Player chooses refund method on cancellation of a prepaid booking:
--        - 'lounge_credit': instant credit per (player, lounge) with full
--          traceable ledger; refund request closes as 'settled_by_credit'.
--        - 'cash_at_lounge': creates open refund request for the cashier loop.
--   3. Cashier loop: explicit Yes/No prompt ("has this customer's money been
--      returned?"), re-asked every 30 minutes (single constant) and on every
--      new shift until answered. Yes closes as 'returned' against a named
--      staff member and notifies the player (naming amount + lounge). Reject
--      stores reason and closes as 'rejected' without sending the money-back
--      notification.
--   4. Active bookings cap: max 2 simultaneous active bookings per player
--      (single constant with rationale).
--
-- LEDGER / SHIFT-CLOSE SCOPE (explicit):
--   `public.customer_refund_requests` is a RECORD ONLY. Confirming "yes" marks
--   the request returned and notifies the player, but it does NOT post a refund
--   movement to `private.booking_money_movements`. Therefore the lounge money
--   ledger and shift close / payout reconciliation do NOT see this refund
--   automatically. The lounge must record the actual cash return through the
--   existing refund/reversal flow; this table is the confirmation trail only.
-- ============================================================================

-- Single constant: maximum simultaneous active bookings per player.
-- Exists because cancelling is free (no fee/penalty), so capping active
-- bookings prevents a single player from holding many rooms at once.
CREATE OR REPLACE FUNCTION public.max_active_bookings_per_player()
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $function$
  SELECT 2;
$function$;

REVOKE ALL ON FUNCTION public.max_active_bookings_per_player() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.max_active_bookings_per_player() TO anon, authenticated, service_role;

-- Single constant: cashier refund re-prompt interval in minutes (default 30).
CREATE OR REPLACE FUNCTION public.refund_reprompt_interval_minutes()
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $function$
  SELECT 30;
$function$;

REVOKE ALL ON FUNCTION public.refund_reprompt_interval_minutes() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.refund_reprompt_interval_minutes() TO authenticated, service_role;

-- Extend the canonical allowed-notification-type validator with the dedicated
-- money-returned type. notifications_type_check calls this function, so the
-- insert in respond_to_refund_request is accepted by the real constraint.
CREATE OR REPLACE FUNCTION public.is_allowed_notification_type(p_type text)
 RETURNS boolean
 LANGUAGE sql
 IMMUTABLE
 SET search_path TO ''
AS $function$
  SELECT p_type = ANY (ARRAY[
    'booking',
    'booking_status',
    'booking_no_show',
    'canteen',
    'service_call',
    'client_request',
    'booking_extension_approved',
    'booking_extension_rejected',
    'offer',
    'loyalty',
    'loyalty_points',
    'system',
    'kyc',
    'kyc_submitted',
    'kyc_approved',
    'kyc_rejected',
    'tournament',
    'tournament_payment',
    'tournament_match',
    'tournament_dispute',
    'tournament_waitlist_promoted',
    'tournament_cancelled',
    'tournament_prize',
    'payout',
    'staff_assigned',
    'shift_approved',
    'booking_confirmed',
    'booking_rejected',
    'booking_reminder',
    'booking_completed',
    'staff_action_required',
    'general',
    'booking_cancelled',
    'price_change',
    'info',
    'points_earned',
    'points_redeemed',
    'tier_upgraded',
    'tier_downgraded',
    'tournament_registered',
    'tournament_starting',
    'tournament_won',
    'waitlist_promoted',
    'package',
    'package_expiring',
    'winback',
    'group_invite',
    'group_update',
    'tournament_invite',
    'growth_insight',
    'staff_alert',
    'shift_pending_approval',
    -- Block 6: dedicated cashier-confirmed money-returned notification.
    'booking_refund_returned'
  ]::text[]);
$function$;

REVOKE ALL ON FUNCTION public.is_allowed_notification_type(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_allowed_notification_type(text) TO authenticated, service_role;

-- Track credit applied on bookings so the cashier sees the exact credit amount.
ALTER TABLE public.bookings
  ADD COLUMN IF NOT EXISTS credit_applied numeric NOT NULL DEFAULT 0;

-- Customer cancellation refund requests (supports pending-review cancellations
-- and cashier Yes/No/Reject loop across shifts, logouts, and page reloads).
CREATE TABLE IF NOT EXISTS public.customer_refund_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id uuid NOT NULL REFERENCES public.bookings(id),
  user_id uuid NOT NULL,
  lounge_id uuid NOT NULL REFERENCES public.lounges(id),
  amount numeric NOT NULL CHECK (amount > 0),
  refund_method text NOT NULL CHECK (refund_method IN ('lounge_credit', 'cash_at_lounge')),
  reason text NOT NULL DEFAULT 'player_cancelled',
  status text NOT NULL CHECK (
    status IN ('pending_cashier_confirmation', 'settled_by_credit', 'returned', 'rejected')
  ),
  last_prompted_at timestamp with time zone,
  reprompt_count integer NOT NULL DEFAULT 0,
  resolved_by uuid,
  resolved_at timestamp with time zone,
  rejection_reason text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_customer_refund_requests_lounge_status
  ON public.customer_refund_requests(lounge_id, status, created_at);

CREATE INDEX IF NOT EXISTS idx_customer_refund_requests_user
  ON public.customer_refund_requests(user_id, created_at DESC);

ALTER TABLE public.customer_refund_requests ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS customer_refund_requests_player_read ON public.customer_refund_requests;
CREATE POLICY customer_refund_requests_player_read
  ON public.customer_refund_requests
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Traceable per-player, per-lounge credit ledger (never expires, never cash).
CREATE TABLE IF NOT EXISTS public.lounge_credit_ledger (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL,
  lounge_id uuid NOT NULL REFERENCES public.lounges(id),
  booking_id uuid REFERENCES public.bookings(id),
  refund_request_id uuid REFERENCES public.customer_refund_requests(id),
  movement_type text NOT NULL CHECK (
    movement_type IN ('credit_from_cancellation', 'debit_for_booking')
  ),
  delta_amount numeric NOT NULL CHECK (delta_amount <> 0),
  balance_after numeric NOT NULL CHECK (balance_after >= 0),
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT lounge_credit_traceable CHECK (
    (movement_type = 'credit_from_cancellation' AND refund_request_id IS NOT NULL AND delta_amount > 0)
    OR (movement_type = 'debit_for_booking' AND booking_id IS NOT NULL AND delta_amount < 0)
  )
);

CREATE INDEX IF NOT EXISTS idx_lounge_credit_ledger_user_lounge
  ON public.lounge_credit_ledger(user_id, lounge_id, created_at DESC);

ALTER TABLE public.lounge_credit_ledger ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS lounge_credit_ledger_player_read ON public.lounge_credit_ledger;
CREATE POLICY lounge_credit_ledger_player_read
  ON public.lounge_credit_ledger
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

-- Current credit balance for (user, lounge), derived strictly from the ledger.
CREATE OR REPLACE FUNCTION public.get_player_lounge_credit_balance(
  p_user_id uuid,
  p_lounge_id uuid
)
RETURNS numeric
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
  SELECT COALESCE(
    (
      SELECT l.balance_after
      FROM public.lounge_credit_ledger l
      WHERE l.user_id = p_user_id
        AND l.lounge_id = p_lounge_id
      ORDER BY l.created_at DESC, l.id DESC
      LIMIT 1
    ),
    0::numeric
  );
$function$;

REVOKE ALL ON FUNCTION public.get_player_lounge_credit_balance(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_player_lounge_credit_balance(uuid, uuid) TO authenticated, service_role;

-- Spend per-lounge credit on a booking (traceable debit entry).
CREATE OR REPLACE FUNCTION public.apply_player_lounge_credit_to_booking(
  p_user_id uuid,
  p_lounge_id uuid,
  p_booking_id uuid,
  p_booking_total numeric
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_balance numeric;
  v_to_apply numeric;
  v_new_balance numeric;
BEGIN
  IF p_user_id IS NULL OR p_lounge_id IS NULL OR p_booking_id IS NULL THEN
    RETURN jsonb_build_object('applied', 0, 'balance_after', 0);
  END IF;

  PERFORM pg_advisory_xact_lock(
    hashtextextended(p_user_id::text || ':' || p_lounge_id::text, 0)
  );

  v_balance := public.get_player_lounge_credit_balance(p_user_id, p_lounge_id);
  v_to_apply := ROUND(LEAST(GREATEST(0, v_balance), GREATEST(0, COALESCE(p_booking_total, 0))), 2);

  IF v_to_apply <= 0 THEN
    RETURN jsonb_build_object('applied', 0, 'balance_after', v_balance);
  END IF;

  v_new_balance := ROUND(v_balance - v_to_apply, 2);

  INSERT INTO public.lounge_credit_ledger (
    user_id,
    lounge_id,
    booking_id,
    movement_type,
    delta_amount,
    balance_after
  ) VALUES (
    p_user_id,
    p_lounge_id,
    p_booking_id,
    'debit_for_booking',
    -v_to_apply,
    v_new_balance
  );

  UPDATE public.bookings
  SET credit_applied = v_to_apply
  WHERE id = p_booking_id;

  RETURN jsonb_build_object(
    'applied', v_to_apply,
    'balance_after', v_new_balance,
    'payable_after_credit', GREATEST(0, ROUND(COALESCE(p_booking_total, 0) - v_to_apply, 2))
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.apply_player_lounge_credit_to_booking(uuid, uuid, uuid, numeric) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.apply_player_lounge_credit_to_booking(uuid, uuid, uuid, numeric) TO service_role;

-- Enforce simultaneous active bookings cap (max 2 per player).
CREATE OR REPLACE FUNCTION public.enforce_active_bookings_cap()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_cap CONSTANT integer := public.max_active_bookings_per_player();
  v_active_count integer;
  v_blocking jsonb;
BEGIN
  -- Walk-in counter bookings (user_id IS NULL) are not subject to the player cap.
  IF NEW.user_id IS NULL THEN
    RETURN NEW;
  END IF;

  -- A multi-room checkout (create_my_booking_checkout) enforces the cap once for
  -- the whole checkout before inserting its rows and sets this transaction-local
  -- marker; per-row enforcement here would reject the 2nd room halfway through.
  IF current_setting('playspot.checkout_cap_managed', true) = '1' THEN
    RETURN NEW;
  END IF;

  -- Only enforce when inserting an active booking status.
  IF NEW.status::text IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show') THEN
    RETURN NEW;
  END IF;

  PERFORM pg_advisory_xact_lock(hashtextextended('active_cap:' || NEW.user_id::text, 0));

  SELECT
    count(*)::integer,
    COALESCE(
      jsonb_agg(
        jsonb_build_object(
          'id', b.id,
          'lounge_id', b.lounge_id,
          'date', b.date,
          'start_time', COALESCE(b.start_time, b.start_at),
          'status', b.status::text
        )
        ORDER BY b.date, COALESCE(b.start_time, b.start_at)
      ),
      '[]'::jsonb
    )
  INTO v_active_count, v_blocking
  FROM public.bookings b
  WHERE b.user_id = NEW.user_id
    AND b.status::text NOT IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show');

  IF v_active_count >= v_cap THEN
    RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap
      USING ERRCODE = 'P0001',
            DETAIL = jsonb_build_object(
              'code', 'ACTIVE_BOOKINGS_CAP_REACHED',
              'cap', v_cap,
              'active_bookings', v_blocking,
              'message_ar', format(
                'لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.',
                v_cap
              )
            )::text;
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_bookings_enforce_active_cap ON public.bookings;
CREATE TRIGGER trg_bookings_enforce_active_cap
  BEFORE INSERT
  ON public.bookings
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_active_bookings_cap();

-- Cancel booking before start with full refund entitlement (no fee/penalty).
-- The live function is cancel_my_booking(uuid, text). Drop it before creating
-- the 3-argument version so Postgres replaces it instead of creating an
-- ambiguous overload that would leave the old body reachable.
DROP FUNCTION IF EXISTS public.cancel_my_booking(uuid, text);

CREATE OR REPLACE FUNCTION public.cancel_my_booking(
  p_booking_id uuid,
  p_reason text DEFAULT 'player_cancelled'::text,
  p_refund_method text DEFAULT 'cash_at_lounge'::text
)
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

  -- Full prepaid amount is refundable with zero fee / zero deduction.
  IF v_booking.payment_status = 'paid' THEN
    v_paid_amount := GREATEST(0, COALESCE(v_booking.total_price, 0));
  ELSIF COALESCE(v_booking.deposit_paid, false) IS TRUE
        OR v_booking.payment_status = 'partial' THEN
    v_paid_amount := GREATEST(0, COALESCE(v_booking.deposit_amount, 0));
  ELSE
    v_paid_amount := 0;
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
      v_prev_balance := public.get_player_lounge_credit_balance(v_user_id, v_booking.lounge_id);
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
    'credit_balance_after', CASE WHEN v_method = 'lounge_credit' AND v_paid_amount > 0 THEN v_new_balance ELSE NULL END,
    'message_ar', CASE
      WHEN v_paid_amount <= 0 THEN 'تم إلغاء الحجز بنجاح.'
      WHEN v_method = 'lounge_credit' THEN 'تم إلغاء الحجز وإضافة كامل المبلغ المدفوع كرصيد لك في هذه الصالة لاستخدامه في حجزك القادم.'
      ELSE 'تم إلغاء الحجز وتسجيل طلب استرداد كامل المبلغ المدفوع من الصالة نقداً عند الكاونتر.'
    END
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.cancel_my_booking(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.cancel_my_booking(uuid, text, text) TO authenticated, service_role;

-- Cashier loop: list open refund requests for a lounge (survives shifts/reloads).
CREATE OR REPLACE FUNCTION public.list_pending_lounge_refund_requests(
  p_lounge_id uuid,
  p_is_new_shift boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_interval_mins CONSTANT integer := public.refund_reprompt_interval_minutes();
  v_items jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(p_lounge_id, 'billing_checkout')
     AND NOT public.has_lounge_permission(p_lounge_id, 'bookings.manage') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;

  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'id', r.id,
        'booking_id', r.booking_id,
        'user_id', r.user_id,
        'customer_name', COALESCE(NULLIF(pg_catalog.btrim(p.full_name), ''), 'عميل'),
        'lounge_id', r.lounge_id,
        'amount', r.amount,
        'refund_method', r.refund_method,
        'reason', r.reason,
        'status', r.status,
        'last_prompted_at', r.last_prompted_at,
        'reprompt_count', r.reprompt_count,
        'created_at', r.created_at,
        'due_for_prompt', (
          p_is_new_shift IS TRUE
          OR r.last_prompted_at IS NULL
          OR r.last_prompted_at <= now() - pg_catalog.make_interval(mins => v_interval_mins)
        )
      )
      ORDER BY r.created_at ASC
    ),
    '[]'::jsonb
  )
  INTO v_items
  FROM public.customer_refund_requests r
  LEFT JOIN public.profiles p ON p.id = r.user_id
  WHERE r.lounge_id = p_lounge_id
    AND r.status = 'pending_cashier_confirmation';

  RETURN jsonb_build_object(
    'reprompt_interval_minutes', v_interval_mins,
    'items', v_items
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.list_pending_lounge_refund_requests(uuid, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_pending_lounge_refund_requests(uuid, boolean) TO authenticated, service_role;

-- Cashier loop: respond Yes (returned), No (keep open & re-ask), or Reject (with reason).
-- Operates strictly on one request at a time against a named staff member (no bulk-close).
CREATE OR REPLACE FUNCTION public.respond_to_refund_request(
  p_request_id uuid,
  p_action text,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_req public.customer_refund_requests%ROWTYPE;
  v_lounge_name text;
  v_clean_action text := lower(COALESCE(pg_catalog.btrim(p_action), ''));
  v_clean_reason text := NULLIF(pg_catalog.btrim(p_rejection_reason), '');
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF v_clean_action NOT IN ('yes', 'no', 'reject') THEN
    RAISE EXCEPTION 'INVALID_REFUND_RESPONSE_ACTION' USING ERRCODE = '22023';
  END IF;

  SELECT * INTO v_req
  FROM public.customer_refund_requests
  WHERE id = p_request_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'REFUND_REQUEST_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  IF NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(v_req.lounge_id, 'billing_checkout')
     AND NOT public.has_lounge_permission(v_req.lounge_id, 'bookings.manage') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;

  IF v_req.status <> 'pending_cashier_confirmation' THEN
    RAISE EXCEPTION 'REFUND_REQUEST_ALREADY_CLOSED' USING ERRCODE = '55000';
  END IF;

  IF v_clean_action = 'no' THEN
    UPDATE public.customer_refund_requests
    SET
      last_prompted_at = now(),
      reprompt_count = reprompt_count + 1,
      updated_at = now()
    WHERE id = p_request_id;

    RETURN jsonb_build_object(
      'request_id', p_request_id,
      'status', 'pending_cashier_confirmation',
      'reprompt_interval_minutes', public.refund_reprompt_interval_minutes()
    );
  END IF;

  IF v_clean_action = 'reject' THEN
    IF v_clean_reason IS NULL THEN
      RAISE EXCEPTION 'REJECTION_REASON_REQUIRED' USING ERRCODE = '22023';
    END IF;

    UPDATE public.customer_refund_requests
    SET
      status = 'rejected',
      rejection_reason = v_clean_reason,
      resolved_by = v_actor,
      resolved_at = now(),
      updated_at = now()
    WHERE id = p_request_id;

    -- Distinct from 'returned': do NOT send the money-back notification.
    RETURN jsonb_build_object(
      'request_id', p_request_id,
      'status', 'rejected',
      'rejection_reason', v_clean_reason,
      'resolved_by', v_actor
    );
  END IF;

  -- Action = 'yes': confirm money returned, record named staff + time, notify player.
  SELECT COALESCE(NULLIF(pg_catalog.btrim(l.name), ''), 'الصالة')
  INTO v_lounge_name
  FROM public.lounges l
  WHERE l.id = v_req.lounge_id;

  UPDATE public.customer_refund_requests
  SET
    status = 'returned',
    resolved_by = v_actor,
    resolved_at = now(),
    updated_at = now()
  WHERE id = p_request_id;

  -- Real public.notifications schema: title/body + localized title_ar/body_ar
  -- (+ _en) and metadata (there is no `data` column).
  INSERT INTO public.notifications (
    user_id,
    title,
    title_ar,
    title_en,
    body,
    body_ar,
    body_en,
    type,
    metadata,
    lounge_id
  ) VALUES (
    v_req.user_id,
    'Refund returned by the lounge',
    'تم رد المبلغ من الصالة',
    'Refund returned by the lounge',
    format(
      'أكدت صالة %s رد مبلغ %s ج.م إليك بنجاح.',
      v_lounge_name,
      to_char(v_req.amount, 'FM999999990.00')
    ),
    format(
      'أكدت صالة %s رد مبلغ %s ج.م إليك بنجاح.',
      v_lounge_name,
      to_char(v_req.amount, 'FM999999990.00')
    ),
    format(
      'Lounge %s confirmed that EGP %s was returned to you.',
      v_lounge_name,
      to_char(v_req.amount, 'FM999999990.00')
    ),
    'booking_refund_returned',
    jsonb_build_object(
      'booking_id', v_req.booking_id,
      'refund_request_id', v_req.id,
      'lounge_id', v_req.lounge_id,
      'lounge_name', v_lounge_name,
      'amount', v_req.amount
    ),
    v_req.lounge_id
  );

  RETURN jsonb_build_object(
    'request_id', p_request_id,
    'status', 'returned',
    'resolved_by', v_actor,
    'amount', v_req.amount,
    'lounge_name', v_lounge_name
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.respond_to_refund_request(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.respond_to_refund_request(uuid, text, text) TO authenticated, service_role;

-- ============================================================================
-- Block 6 (item 2): wire per-lounge credit into checkout.
--
-- quote_my_booking_checkout is built from the CURRENT definition (Block 2:
-- activity_checkout_quotes branch + cash-unlock fields) and adds the player's
-- lounge credit balance, the credit applied to this quote, and the payable
-- after credit. It also enforces the 2-active-bookings cap once for the whole
-- checkout instead of per inserted row.
-- ============================================================================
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
  v_final_total numeric := 0;
  v_credit_balance numeric := 0;
  v_credit_applied numeric := 0;
  v_payable_after_credit numeric := 0;
  v_deposit jsonb;
  v_deposit_amount numeric := 0;
  v_active_count integer := 0;
  v_requested_rooms integer := 0;
  v_cap integer := public.max_active_bookings_per_player();
  v_blocking jsonb := '[]'::jsonb;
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

  -- Activity branch (restored verbatim from the current definition).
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

  -- Active-bookings cap checked once for the whole checkout (existing active
  -- bookings + requested rooms), with a message naming the cap and the
  -- blocking bookings.
  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, '[]'::jsonb));
  SELECT count(*)::integer,
         COALESCE(jsonb_agg(jsonb_build_object(
           'id', b.id, 'date', b.date,
           'start_time', COALESCE(b.start_time, b.start_at),
           'status', b.status::text
         ) ORDER BY b.date, COALESCE(b.start_time, b.start_at)), '[]'::jsonb)
  INTO v_active_count, v_blocking
  FROM public.bookings b
  WHERE b.user_id = v_user_id
    AND b.status::text NOT IN ('cancelled', 'rejected', 'expired', 'completed', 'no_show');

  IF v_active_count + v_requested_rooms > v_cap THEN
    RAISE EXCEPTION 'ACTIVE_BOOKINGS_CAP_REACHED:%', v_cap
      USING ERRCODE = 'P0001',
            DETAIL = jsonb_build_object(
              'code', 'ACTIVE_BOOKINGS_CAP_REACHED',
              'cap', v_cap,
              'active_bookings', v_blocking,
              'message_ar', format(
                'لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. لديك %s حجز/حجوزات نشطة: %s. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.',
                v_cap,
                v_active_count,
                COALESCE((
                  SELECT string_agg(
                    to_char((x->>'date')::date, 'YYYY-MM-DD') || ' ' || COALESCE(x->>'start_time', ''),
                    '، '
                  )
                  FROM jsonb_array_elements(v_blocking) x
                ), '')
              )
            )::text;
  END IF;

  -- Credit applied to this quote (capped at the final total).
  v_final_total := GREATEST(0, COALESCE((v_quote->>'final_total')::numeric, 0));
  IF v_lounge_id IS NOT NULL THEN
    v_credit_balance := public.get_player_lounge_credit_balance(v_user_id, v_lounge_id);
  END IF;
  v_credit_applied := ROUND(LEAST(GREATEST(0, v_credit_balance), v_final_total), 2);
  v_payable_after_credit := GREATEST(0, ROUND(v_final_total - v_credit_applied, 2));

  -- Keep the deposit as computed on the full total (credit reduces the amount
  -- at the lounge), but expose remaining after credit explicitly.
  v_deposit := v_quote->'reservation_deposit';
  IF v_deposit IS NOT NULL AND jsonb_typeof(v_deposit) = 'object' THEN
    v_deposit_amount := GREATEST(0, COALESCE((v_deposit->>'amount')::numeric, 0));
    v_deposit := v_deposit || jsonb_build_object(
      'remaining_at_lounge', GREATEST(0, ROUND(v_payable_after_credit - v_deposit_amount, 2))
    );
    v_quote := v_quote || jsonb_build_object('reservation_deposit', v_deposit);
  END IF;

  RETURN v_quote || jsonb_build_object(
    'allow_cash_payment', COALESCE(v_allow_cash, false),
    'require_prepaid_first_time', v_require_prepaid,
    'completed_bookings_at_lounge', v_completed_count,
    'cash_unlock_threshold', v_cash_unlock_threshold,
    'remaining_bookings_for_cash', v_remaining_for_cash,
    'cash_available', v_cash_available,
    'lounge_credit_balance', v_credit_balance,
    'credit_applied', v_credit_applied,
    'payable_after_credit', v_payable_after_credit
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.quote_my_booking_checkout(uuid, jsonb, jsonb, text) TO authenticated, service_role;

-- ============================================================================
-- create_my_booking_checkout: enforce the cap once for the whole checkout and
-- consume per-lounge credit across the created bookings. Patched onto the
-- current definition so every existing branch (activity, voucher, canteen,
-- replay) is preserved.
-- ============================================================================
DO $patch$
DECLARE s text;
BEGIN
  s := replace(pg_get_functiondef('public.create_my_booking_checkout(uuid,jsonb,jsonb,text,text,text,text,text)'::regprocedure), chr(13), '');
  IF position('  v_persisted_total numeric;' IN s) = 0
     OR position('  FOR v_room IN' IN s) = 0
     OR position('    v_primary := false;' IN s) = 0
     OR position('  v_quote := jsonb_build_object(' IN s) = 0 THEN
    RAISE EXCEPTION 'BLOCK6_CREATE_CHECKOUT_PREIMAGE_MISMATCH';
  END IF;

  s := replace(s,
    '  v_persisted_total numeric;',
    '  v_persisted_total numeric;' || chr(10) ||
    '  v_credit_res jsonb;' || chr(10) ||
    '  v_active_count integer := 0;' || chr(10) ||
    '  v_requested_rooms integer := 0;' || chr(10) ||
    '  v_cap integer := public.max_active_bookings_per_player();' || chr(10) ||
    '  v_blocking jsonb := ''[]''::jsonb;');

  -- Cap check once for the whole checkout + bypass the per-row trigger.
  s := replace(s,
    '  FOR v_room IN',
    '  SELECT count(*)::integer,' || chr(10) ||
    '         COALESCE(jsonb_agg(jsonb_build_object(' || chr(10) ||
    '           ''id'', b.id, ''date'', b.date,' || chr(10) ||
    '           ''start_time'', COALESCE(b.start_time, b.start_at),' || chr(10) ||
    '           ''status'', b.status::text' || chr(10) ||
    '         ) ORDER BY b.date, COALESCE(b.start_time, b.start_at)), ''[]''::jsonb)' || chr(10) ||
    '  INTO v_active_count, v_blocking' || chr(10) ||
    '  FROM public.bookings b' || chr(10) ||
    '  WHERE b.user_id = v_user_id' || chr(10) ||
    '    AND b.status::text NOT IN (''cancelled'', ''rejected'', ''expired'', ''completed'', ''no_show'');' || chr(10) ||
    '  v_requested_rooms := jsonb_array_length(COALESCE(p_room_requests, ''[]''::jsonb));' || chr(10) ||
    '  IF v_active_count + v_requested_rooms > v_cap THEN' || chr(10) ||
    '    RAISE EXCEPTION ''ACTIVE_BOOKINGS_CAP_REACHED:%'', v_cap' || chr(10) ||
    '      USING ERRCODE = ''P0001'',' || chr(10) ||
    '            DETAIL = jsonb_build_object(' || chr(10) ||
    '              ''code'', ''ACTIVE_BOOKINGS_CAP_REACHED'',' || chr(10) ||
    '              ''cap'', v_cap,' || chr(10) ||
    '              ''active_bookings'', v_blocking,' || chr(10) ||
    '              ''message_ar'', format(' || chr(10) ||
    '                ''لا يمكنك الاحتفاظ بأكثر من %s حجوزات نشطة في الوقت نفسه. لديك %s حجز/حجوزات نشطة: %s. يُرجى إلغاء أحد حجوزاتك الحالية أو إتمامه قبل إنشاء حجز جديد.'',' || chr(10) ||
    '                v_cap, v_active_count,' || chr(10) ||
    '                COALESCE((SELECT string_agg(to_char((x->>''date'')::date, ''YYYY-MM-DD'') || '' '' || COALESCE(x->>''start_time'', ''''), ''، '') FROM jsonb_array_elements(v_blocking) x), '''')' || chr(10) ||
    '              )' || chr(10) ||
    '            )::text;' || chr(10) ||
    '  END IF;' || chr(10) ||
    '  PERFORM set_config(''playspot.checkout_cap_managed'', ''1'', true);' || chr(10) ||
    '  FOR v_room IN');

  s := replace(s,
    '    v_primary := false;' || chr(10) || '  END LOOP;',
    '    v_primary := false;' || chr(10) || '  END LOOP;' || chr(10) ||
    '  PERFORM set_config(''playspot.checkout_cap_managed'', ''0'', true);');

  -- Consume per-lounge credit across the created bookings before returning.
  s := replace(s,
    '  v_quote := jsonb_build_object(',
    '  FOR v_booking IN' || chr(10) ||
    '    SELECT b.* FROM jsonb_array_elements_text(v_booking_ids)' || chr(10) ||
    '      WITH ORDINALITY ids(id, ord)' || chr(10) ||
    '    JOIN public.bookings b ON b.id = ids.id::uuid' || chr(10) ||
    '    ORDER BY ids.ord' || chr(10) ||
    '  LOOP' || chr(10) ||
    '    v_credit_res := public.apply_player_lounge_credit_to_booking(' || chr(10) ||
    '      v_user_id, v_lounge_id, v_booking.id, v_booking.total_price' || chr(10) ||
    '    );' || chr(10) ||
    '  END LOOP;' || chr(10) ||
    '  v_quote := jsonb_build_object(');

  EXECUTE s;
END $patch$;

-- Allow cashier Realtime subscriptions on customer_refund_requests to receive
-- INSERT/UPDATE events immediately (PendingRefundsPanel).
DO $pub$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_publication WHERE pubname = 'supabase_realtime')
     AND NOT EXISTS (
       SELECT 1 FROM pg_publication_tables
       WHERE pubname = 'supabase_realtime'
         AND schemaname = 'public'
         AND tablename = 'customer_refund_requests'
     ) THEN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.customer_refund_requests;
  END IF;
END
$pub$;
