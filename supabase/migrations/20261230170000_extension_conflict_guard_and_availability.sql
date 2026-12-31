-- Harden booking extension conflict validation:
-- 1. Add private.check_booking_extension_conflict checking BOTH overlapping bookings
--    (COALESCE(cashier_capacity_period, booking_period)) AND active unexpired booking_holds.
-- 2. Expose public.check_booking_extension_availability(p_booking_id, p_additional_minutes)
--    for proactive Dashboard & Mobile UI validation before submitting or approving.
-- 3. Merge conflict availability metadata into public.quote_booking_extension.
-- 4. Guard public.request_booking_extension, public.approve_booking_extension, and
--    public.extend_booking_session with room advisory locks and structured
--    BOOKING_EXTENSION_CONFLICT (SQLSTATE 23P01) details including next_start_time
--    and max_available_minutes.

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

CREATE OR REPLACE FUNCTION private.check_booking_extension_conflict(
  p_booking public.bookings,
  p_additional_minutes integer
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_start_ts timestamp without time zone;
  v_current_end timestamp without time zone;
  v_new_end timestamp without time zone;
  v_booking_conflict_start timestamp without time zone;
  v_hold_conflict_start timestamp without time zone;
  v_conflict_start timestamp without time zone;
  v_conflict_type text;
  v_max_available_minutes integer;
BEGIN
  IF p_booking.id IS NULL OR p_booking.room_id IS NULL THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  v_start_ts := (p_booking.date + p_booking.start_time)::timestamp;
  v_current_end := v_start_ts + make_interval(mins => COALESCE(p_booking.duration_minutes, 0));
  v_new_end := v_current_end + make_interval(mins => p_additional_minutes);

  -- Earliest overlapping active/pending/upcoming booking on the same room
  SELECT MIN(lower(COALESCE(nb.cashier_capacity_period, nb.booking_period)))
  INTO v_booking_conflict_start
  FROM public.bookings AS nb
  WHERE nb.id <> p_booking.id
    AND nb.room_id = p_booking.room_id
    AND nb.status IN (
      'pending'::public.booking_status,
      'upcoming'::public.booking_status,
      'in_progress'::public.booking_status
    )
    AND COALESCE(nb.cashier_capacity_period, nb.booking_period) IS NOT NULL
    AND COALESCE(nb.cashier_capacity_period, nb.booking_period)
        && pg_catalog.tsrange(v_start_ts, v_new_end, '[)')
    AND (
      nb.status <> 'pending'::public.booking_status
      OR nb.expires_at IS NULL
      OR nb.expires_at > now()
    );

  -- Earliest overlapping active hold on the same room
  SELECT MIN(h.start_at)
  INTO v_hold_conflict_start
  FROM public.booking_holds AS h
  WHERE h.room_id = p_booking.room_id
    AND h.released_at IS NULL
    AND h.expires_at > now()
    AND pg_catalog.tsrange(h.start_at, h.end_at, '[)')
        && pg_catalog.tsrange(v_current_end, v_new_end, '[)');

  IF v_booking_conflict_start IS NOT NULL
     AND (v_hold_conflict_start IS NULL OR v_booking_conflict_start <= v_hold_conflict_start) THEN
    v_conflict_start := v_booking_conflict_start;
    v_conflict_type := 'booking';
  ELSIF v_hold_conflict_start IS NOT NULL THEN
    v_conflict_start := v_hold_conflict_start;
    v_conflict_type := 'hold';
  END IF;

  IF v_conflict_start IS NOT NULL THEN
    v_max_available_minutes := GREATEST(
      0,
      floor(extract(epoch FROM (v_conflict_start - v_current_end)) / 60.0)::integer
    );
    RETURN jsonb_build_object(
      'available', false,
      'conflict_type', v_conflict_type,
      'next_start_time', to_char(v_conflict_start::time, 'HH24:MI:SS'),
      'next_start_at', to_char(v_conflict_start, 'YYYY-MM-DD"T"HH24:MI:SS'),
      'max_available_minutes', v_max_available_minutes,
      'current_end_time', to_char(v_current_end::time, 'HH24:MI:SS'),
      'requested_end_time', to_char(v_new_end::time, 'HH24:MI:SS')
    );
  END IF;

  RETURN jsonb_build_object(
    'available', true,
    'conflict_type', NULL,
    'next_start_time', NULL,
    'next_start_at', NULL,
    'max_available_minutes', NULL,
    'current_end_time', to_char(v_current_end::time, 'HH24:MI:SS'),
    'requested_end_time', to_char(v_new_end::time, 'HH24:MI:SS')
  );
END;
$function$;

REVOKE ALL ON FUNCTION private.check_booking_extension_conflict(public.bookings, integer)
  FROM PUBLIC, anon, authenticated, service_role, supabase_auth_admin;

CREATE OR REPLACE FUNCTION public.check_booking_extension_availability(
  p_booking_id uuid,
  p_additional_minutes integer
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF p_additional_minutes IS NULL
     OR p_additional_minutes <= 0
     OR p_additional_minutes > 720 THEN
    RAISE EXCEPTION 'INVALID_EXTENSION_MINUTES' USING ERRCODE = '22023';
  END IF;

  SELECT b.* INTO v_booking
  FROM public.bookings b
  WHERE b.id = p_booking_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  IF v_booking.user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'sessions_control')
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'bookings.manage')
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'bookings.view') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_HAS_NO_EXTENSION' USING ERRCODE = '22023';
  END IF;

  RETURN private.check_booking_extension_conflict(v_booking, p_additional_minutes);
END;
$function$;

REVOKE ALL ON FUNCTION public.check_booking_extension_availability(uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.check_booking_extension_availability(uuid, integer) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.quote_booking_extension(
  p_booking_id uuid,
  p_requested_minutes integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
  v_quote jsonb;
  v_avail jsonb;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF p_requested_minutes IS NULL
     OR p_requested_minutes <= 0
     OR p_requested_minutes > 720 THEN
    RAISE EXCEPTION 'INVALID_EXTENSION_MINUTES' USING ERRCODE = '22023';
  END IF;

  SELECT b.* INTO v_booking
  FROM public.bookings b
  WHERE b.id = p_booking_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  IF v_booking.user_id IS DISTINCT FROM auth.uid()
     AND NOT public.is_super_admin()
     AND NOT public.has_lounge_permission(v_booking.lounge_id, 'sessions_control') THEN
    RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_HAS_NO_EXTENSION' USING ERRCODE = '22023';
  END IF;

  v_quote := private.booking_extension_quote(v_booking, p_requested_minutes);
  v_avail := private.check_booking_extension_conflict(v_booking, p_requested_minutes);

  RETURN v_quote || jsonb_build_object(
    'available', COALESCE((v_avail->>'available')::boolean, true),
    'has_conflict', NOT COALESCE((v_avail->>'available')::boolean, true),
    'conflict_type', v_avail->>'conflict_type',
    'next_booking_start_time', v_avail->>'next_start_time',
    'max_available_minutes', (v_avail->>'max_available_minutes')::integer,
    'availability', v_avail
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.quote_booking_extension(uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.quote_booking_extension(uuid, integer) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.request_booking_extension(
  p_booking_id uuid,
  p_requested_minutes integer
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
  v_quote jsonb;
  v_avail jsonb;
  v_extension_cost numeric := 0;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF p_requested_minutes IS NULL
     OR p_requested_minutes <= 0
     OR p_requested_minutes > 720 THEN
    RAISE EXCEPTION 'Invalid extension minutes' USING ERRCODE = '22023';
  END IF;

  SELECT b.*
  INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
    AND b.user_id = auth.uid()
    AND b.status = 'in_progress'::public.booking_status
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active booking not found for current user'
      USING ERRCODE = '42501';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_HAS_NO_EXTENSION' USING ERRCODE = '22023';
  END IF;

  IF COALESCE(v_booking.extension_status, 'none') = 'pending' THEN
    RAISE EXCEPTION 'Extension request already pending'
      USING ERRCODE = '55000';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_booking.room_id::text, 0)
  );

  v_avail := private.check_booking_extension_conflict(v_booking, p_requested_minutes);
  IF COALESCE((v_avail->>'available')::boolean, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'BOOKING_EXTENSION_CONFLICT'
      USING ERRCODE = '23P01', DETAIL = v_avail::text;
  END IF;

  v_quote := private.booking_extension_quote(v_booking, p_requested_minutes);
  v_extension_cost := COALESCE((v_quote->>'extension_cost')::numeric, 0);

  UPDATE public.bookings
  SET extension_status = 'pending',
      requested_extension_minutes = p_requested_minutes,
      updated_at = now()
  WHERE id = p_booking_id;

  RETURN jsonb_build_object(
    'success', true,
    'booking_id', p_booking_id,
    'extension_status', 'pending',
    'requested_extension_minutes', p_requested_minutes,
    'extension_cost', v_extension_cost,
    'quote', v_quote
  );
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.request_booking_extension(uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_booking_extension(uuid, integer) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.approve_booking_extension(
  p_booking_id uuid,
  p_additional_cost numeric DEFAULT NULL::numeric,
  p_payment_method text DEFAULT 'cash'::text,
  p_operation_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_saved private.booking_extension_receipts%ROWTYPE;
  v_booking public.bookings%ROWTYPE;
  v_new_duration integer;
  v_new_end timestamp without time zone;
  v_new_end_time time without time zone;
  v_hourly_rate numeric;
  v_cost numeric;
  v_avail jsonb;
  v_receipt jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF p_operation_id IS NOT NULL THEN
    SELECT * INTO v_saved
    FROM private.booking_extension_receipts
    WHERE operation_id = p_operation_id;
    IF FOUND THEN
      IF v_saved.booking_id IS DISTINCT FROM p_booking_id
         OR v_saved.actor_id IS DISTINCT FROM v_actor
         OR v_saved.kind <> 'approve' THEN
        RAISE EXCEPTION 'EXTENSION_OPERATION_ID_CONFLICT' USING ERRCODE = '23505';
      END IF;
      RETURN v_saved.receipt || jsonb_build_object('idempotent', true);
    END IF;
  END IF;

  SELECT b.* INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  PERFORM private.assert_lounge_operator(v_booking.lounge_id, true);

  IF v_booking.status NOT IN ('upcoming'::public.booking_status, 'in_progress'::public.booking_status)
     OR COALESCE(v_booking.extension_status, 'none') <> 'pending'
     OR COALESCE(v_booking.requested_extension_minutes, 0) <= 0 THEN
    RAISE EXCEPTION 'NO_ELIGIBLE_PENDING_EXTENSION' USING ERRCODE = '55000';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_HAS_NO_EXTENSION' USING ERRCODE = '22023';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_booking.room_id::text, 0)
  );

  SELECT CASE
           WHEN lower(COALESCE(v_booking.play_mode, '')) = 'single' THEN r.hourly_rate_single
           ELSE r.hourly_rate_multi
         END
  INTO v_hourly_rate
  FROM public.rooms AS r
  WHERE r.id = v_booking.room_id
    AND r.lounge_id = v_booking.lounge_id;

  IF v_hourly_rate IS NULL OR v_hourly_rate < 0 THEN
    RAISE EXCEPTION 'ROOM_RATE_NOT_CONFIGURED' USING ERRCODE = '22023';
  END IF;

  v_new_duration := COALESCE(v_booking.duration_minutes, 0) + v_booking.requested_extension_minutes;
  IF v_new_duration <= 0 OR v_new_duration > 1440 THEN
    RAISE EXCEPTION 'INVALID_TOTAL_SESSION_DURATION' USING ERRCODE = '22023';
  END IF;

  v_new_end := v_booking.date + v_booking.start_time + make_interval(mins => v_new_duration);
  v_new_end_time := v_new_end::time;
  v_cost := (private.booking_extension_quote(v_booking, v_booking.requested_extension_minutes)->>'extension_cost')::numeric;

  v_avail := private.check_booking_extension_conflict(v_booking, v_booking.requested_extension_minutes);
  IF COALESCE((v_avail->>'available')::boolean, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'BOOKING_EXTENSION_CONFLICT'
      USING ERRCODE = '23P01', DETAIL = v_avail::text;
  END IF;

  UPDATE public.bookings AS b
  SET duration_minutes = v_new_duration,
      end_time = v_new_end_time,
      end_at = v_new_end_time,
      total_price = COALESCE(b.total_price, 0) + v_cost,
      payment_status = CASE WHEN v_cost > 0 AND b.payment_status = 'paid' THEN 'partial' ELSE b.payment_status END,
      extension_status = 'approved',
      requested_extension_minutes = NULL,
      updated_at = now()
  WHERE b.id = p_booking_id;

  IF (SELECT b.total_price FROM public.bookings b WHERE b.id = p_booking_id) IS DISTINCT FROM COALESCE(v_booking.total_price, 0) + v_cost THEN
    RAISE EXCEPTION 'EXTENSION_PRICE_MISMATCH' USING ERRCODE = '22023';
  END IF;

  INSERT INTO public.notifications(
    user_id, lounge_id, title_ar, title_en, body_ar, body_en, type, is_read, metadata
  ) VALUES (
    v_booking.user_id, v_booking.lounge_id,
    'تمت الموافقة على تمديد الحجز ✅', 'Booking Extension Approved ✅',
    'تمت الموافقة على طلب تمديد وقت الحجز بمقدار ' || v_booking.requested_extension_minutes || ' دقيقة.',
    'Your booking extension request was approved for ' || v_booking.requested_extension_minutes || ' minutes.',
    'booking_extension_approved', false,
    jsonb_build_object(
      'booking_id', p_booking_id,
      'extension_minutes', v_booking.requested_extension_minutes,
      'extension_cost', v_cost
    )
  );

  v_receipt := jsonb_build_object(
    'success', true,
    'status', 'approved',
    'booking_id', p_booking_id,
    'new_duration', v_new_duration,
    'new_end_time', v_new_end_time,
    'extension_cost', v_cost,
    'new_total', COALESCE(v_booking.total_price, 0) + v_cost,
    'shift_payment_recorded', false
  );

  IF p_operation_id IS NOT NULL THEN
    INSERT INTO private.booking_extension_receipts(
      operation_id, booking_id, actor_id, kind, minutes, receipt
    ) VALUES (
      p_operation_id, p_booking_id, v_actor, 'approve', v_booking.requested_extension_minutes, v_receipt
    );
  END IF;

  RETURN v_receipt;
END;
$function$;

REVOKE ALL ON FUNCTION public.approve_booking_extension(uuid, numeric, text, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.approve_booking_extension(uuid, numeric, text, uuid) TO authenticated, service_role;

CREATE OR REPLACE FUNCTION public.extend_booking_session(
  p_booking_id uuid,
  p_additional_minutes integer,
  p_additional_cost numeric DEFAULT NULL::numeric,
  p_operation_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_actor uuid := auth.uid();
  v_saved private.booking_extension_receipts%ROWTYPE;
  v_booking public.bookings%ROWTYPE;
  v_is_operator boolean := false;
  v_hourly_rate numeric;
  v_extension_cost numeric;
  v_new_duration integer;
  v_new_end timestamp without time zone;
  v_new_end_time time without time zone;
  v_new_total numeric;
  v_avail jsonb;
  v_receipt jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'AUTHENTICATION_REQUIRED' USING ERRCODE = '28000';
  END IF;

  IF p_additional_minutes IS NULL
     OR p_additional_minutes <= 0
     OR p_additional_minutes > 720 THEN
    RAISE EXCEPTION 'INVALID_EXTENSION_MINUTES' USING ERRCODE = '22023';
  END IF;

  IF p_operation_id IS NOT NULL THEN
    SELECT * INTO v_saved
    FROM private.booking_extension_receipts
    WHERE operation_id = p_operation_id;
    IF FOUND THEN
      IF v_saved.booking_id IS DISTINCT FROM p_booking_id
         OR v_saved.actor_id IS DISTINCT FROM v_actor
         OR v_saved.kind <> 'extend'
         OR v_saved.minutes IS DISTINCT FROM p_additional_minutes THEN
        RAISE EXCEPTION 'EXTENSION_OPERATION_ID_CONFLICT' USING ERRCODE = '23505';
      END IF;
      RETURN v_saved.receipt || jsonb_build_object('idempotent', true);
    END IF;
  END IF;

  SELECT b.*
  INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'BOOKING_NOT_FOUND' USING ERRCODE = 'P0002';
  END IF;

  IF v_booking.status NOT IN (
    'upcoming'::public.booking_status,
    'in_progress'::public.booking_status
  ) THEN
    RAISE EXCEPTION 'BOOKING_NOT_EXTENDABLE' USING ERRCODE = '55000';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_HAS_NO_EXTENSION' USING ERRCODE = '22023';
  END IF;

  PERFORM pg_catalog.pg_advisory_xact_lock(
    pg_catalog.hashtextextended(v_booking.room_id::text, 0)
  );

  v_is_operator :=
    public.is_super_admin()
    OR public.has_lounge_permission(v_booking.lounge_id, 'sessions_control');

  IF NOT v_is_operator THEN
    IF v_booking.user_id IS DISTINCT FROM v_actor THEN
      RAISE EXCEPTION 'NOT_AUTHORIZED' USING ERRCODE = '42501';
    END IF;

    IF COALESCE(v_booking.extension_status, 'none') = 'pending' THEN
      RETURN jsonb_build_object(
        'success', true,
        'status', 'pending',
        'already_pending', true,
        'booking_id', p_booking_id,
        'requested_extension_minutes', v_booking.requested_extension_minutes
      );
    END IF;

    v_avail := private.check_booking_extension_conflict(v_booking, p_additional_minutes);
    IF COALESCE((v_avail->>'available')::boolean, false) IS NOT TRUE THEN
      RAISE EXCEPTION 'BOOKING_EXTENSION_CONFLICT'
        USING ERRCODE = '23P01', DETAIL = v_avail::text;
    END IF;

    UPDATE public.bookings
    SET extension_status = 'pending',
        requested_extension_minutes = p_additional_minutes,
        updated_at = now()
    WHERE id = p_booking_id;

    RETURN jsonb_build_object(
      'success', true,
      'status', 'pending',
      'already_pending', false,
      'booking_id', p_booking_id,
      'requested_extension_minutes', p_additional_minutes
    );
  END IF;

  IF COALESCE(v_booking.extension_status, 'none') = 'pending' THEN
    RAISE EXCEPTION 'EXTENSION_ALREADY_PENDING' USING ERRCODE = '55000';
  END IF;

  SELECT CASE
           WHEN lower(COALESCE(v_booking.play_mode, '')) = 'single'
             THEN r.hourly_rate_single
           ELSE r.hourly_rate_multi
         END
  INTO v_hourly_rate
  FROM public.rooms AS r
  WHERE r.id = v_booking.room_id
    AND r.lounge_id = v_booking.lounge_id;

  IF v_hourly_rate IS NULL OR v_hourly_rate < 0 THEN
    RAISE EXCEPTION 'ROOM_RATE_NOT_CONFIGURED' USING ERRCODE = '22023';
  END IF;

  v_new_duration := COALESCE(v_booking.duration_minutes, 0) + p_additional_minutes;
  IF v_new_duration <= 0 OR v_new_duration > 1440 THEN
    RAISE EXCEPTION 'INVALID_TOTAL_SESSION_DURATION' USING ERRCODE = '22023';
  END IF;

  v_new_end := v_booking.date + v_booking.start_time + make_interval(mins => v_new_duration);
  v_new_end_time := v_new_end::time;

  v_avail := private.check_booking_extension_conflict(v_booking, p_additional_minutes);
  IF COALESCE((v_avail->>'available')::boolean, false) IS NOT TRUE THEN
    RAISE EXCEPTION 'BOOKING_EXTENSION_CONFLICT'
      USING ERRCODE = '23P01', DETAIL = v_avail::text;
  END IF;

  v_extension_cost := (private.booking_extension_quote(v_booking, p_additional_minutes)->>'extension_cost')::numeric;
  v_new_total := COALESCE(v_booking.total_price, 0) + v_extension_cost;

  UPDATE public.bookings AS b
  SET duration_minutes = v_new_duration,
      end_time = v_new_end_time,
      end_at = v_new_end_time,
      total_price = v_new_total,
      payment_status = CASE WHEN v_extension_cost > 0 AND b.payment_status = 'paid' THEN 'partial' ELSE b.payment_status END,
      extension_status = 'approved',
      requested_extension_minutes = NULL,
      updated_at = now()
  WHERE b.id = p_booking_id;

  IF (SELECT b.total_price FROM public.bookings b WHERE b.id = p_booking_id) IS DISTINCT FROM v_new_total THEN
    RAISE EXCEPTION 'EXTENSION_PRICE_MISMATCH' USING ERRCODE = '22023';
  END IF;

  v_receipt := jsonb_build_object(
    'success', true,
    'status', 'approved',
    'booking_id', p_booking_id,
    'new_duration', v_new_duration,
    'new_end_time', v_new_end_time,
    'extension_cost', v_extension_cost,
    'new_total', v_new_total,
    'shift_payment_recorded', false
  );

  IF p_operation_id IS NOT NULL THEN
    INSERT INTO private.booking_extension_receipts(
      operation_id, booking_id, actor_id, kind, minutes, receipt
    ) VALUES (
      p_operation_id, p_booking_id, v_actor, 'extend', p_additional_minutes, v_receipt
    );
  END IF;

  RETURN v_receipt;
END;
$function$;

REVOKE ALL ON FUNCTION public.extend_booking_session(uuid, integer, numeric, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.extend_booking_session(uuid, integer, numeric, uuid) TO authenticated, service_role;

COMMIT;
