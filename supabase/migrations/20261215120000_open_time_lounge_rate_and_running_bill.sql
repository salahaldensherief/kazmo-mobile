-- Part B: Open Time, Built For Real (Additive Only)
-- 1. Adds lounges.open_time_hourly_rate (nullable; owner-controlled, no platform default).
-- 2. Adds owner RPC public.set_lounge_open_time_rate(uuid, numeric).
-- 3. Adds server-side running-bill RPC public.get_open_time_running_quote(uuid).
-- 4. Adds customer RPC public.create_my_open_time_booking(uuid, text).
-- 5. Includes open_time_quote inside public.get_active_session_details(uuid).
-- 6. Hardens public.complete_open_time_session(uuid): uses lounge rate, removes hard max-duration block
--    (flags overdue instead of auto-closing or blocking close), and refuses closing without a computed amount.
--
-- IMPORTANT: Commit only; DO NOT apply automatically to hosted Supabase. The owner decides when to run it.

BEGIN;
SET LOCAL lock_timeout = '5s';
SET LOCAL statement_timeout = '30s';

-- 1. Additive lounge-level open-time hourly rate (owner-configured; NULL = not set / disabled).
ALTER TABLE public.lounges
  ADD COLUMN IF NOT EXISTS open_time_hourly_rate numeric(10,2);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'lounges_open_time_hourly_rate_positive'
      AND conrelid = 'public.lounges'::regclass
  ) THEN
    ALTER TABLE public.lounges
      ADD CONSTRAINT lounges_open_time_hourly_rate_positive
      CHECK (open_time_hourly_rate IS NULL OR open_time_hourly_rate > 0);
  END IF;
END;
$$;

-- 2. Owner/manager RPC to set or clear a lounge's open-time hourly rate.
CREATE OR REPLACE FUNCTION public.set_lounge_open_time_rate(
  p_lounge_id uuid,
  p_hourly_rate numeric DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF NOT private.can_operate_playspot_lounge(p_lounge_id) THEN
    RAISE EXCEPTION 'Not authorized for this lounge' USING ERRCODE = '42501';
  END IF;

  IF p_hourly_rate IS NOT NULL AND p_hourly_rate <= 0 THEN
    RAISE EXCEPTION 'OPEN_TIME_RATE_INVALID' USING ERRCODE = '22023';
  END IF;

  UPDATE public.lounges
  SET open_time_hourly_rate = CASE
        WHEN p_hourly_rate IS NULL THEN NULL
        ELSE ROUND(p_hourly_rate, 2)
      END,
      updated_at = now()
  WHERE id = p_lounge_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Lounge not found' USING ERRCODE = '22023';
  END IF;

  RETURN jsonb_build_object(
    'success', true,
    'lounge_id', p_lounge_id,
    'open_time_hourly_rate', CASE
      WHEN p_hourly_rate IS NULL THEN NULL
      ELSE ROUND(p_hourly_rate, 2)
    END
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.set_lounge_open_time_rate(uuid, numeric) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_lounge_open_time_rate(uuid, numeric)
  TO authenticated, service_role, supabase_auth_admin;

-- 3. Authoritative server-side running quote for an open-time session.
--    Follows existing rounding rule: CEIL(elapsed / rounding) * rounding, at least minimum_minutes.
--    Never auto-closes; flags is_overdue when elapsed exceeds soft threshold (room max_minutes or 12h).
CREATE OR REPLACE FUNCTION public.get_open_time_running_quote(
  p_booking_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
  v_room public.rooms%ROWTYPE;
  v_lounge_rate numeric;
  v_now timestamptz := statement_timestamp();
  v_started_at timestamptz;
  v_elapsed_minutes integer;
  v_rounding integer;
  v_minimum integer;
  v_billable_minutes integer;
  v_hourly_rate numeric;
  v_room_total numeric;
  v_extras_total numeric := 0;
  v_running_total numeric;
  v_overdue_threshold integer;
  v_is_overdue boolean := false;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  SELECT b.*
  INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
    AND (
      b.user_id = auth.uid()
      OR private.is_lounge_member(b.lounge_id)
      OR public.is_super_admin()
    );

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Booking not found or not authorized' USING ERRCODE = '42501';
  END IF;

  IF COALESCE(v_booking.is_open_time, false) IS FALSE THEN
    RAISE EXCEPTION 'BOOKING_IS_NOT_OPEN_TIME' USING ERRCODE = '22023';
  END IF;

  SELECT r.*
  INTO v_room
  FROM public.rooms AS r
  WHERE r.id = v_booking.room_id;

  SELECT l.open_time_hourly_rate
  INTO v_lounge_rate
  FROM public.lounges AS l
  WHERE l.id = v_booking.lounge_id;

  v_started_at := COALESCE(v_booking.open_time_started_at, v_booking.created_at, v_now);
  v_elapsed_minutes := GREATEST(
    1,
    CEIL(EXTRACT(EPOCH FROM (COALESCE(v_booking.open_time_ended_at, v_now) - v_started_at)) / 60.0)::integer
  );

  v_rounding := GREATEST(
    1,
    COALESCE(
      NULLIF((v_booking.open_time_pricing_snapshot->>'rounding_minutes')::integer, 0),
      v_room.open_time_rounding_minutes,
      15
    )
  );
  v_minimum := GREATEST(
    1,
    COALESCE(
      NULLIF((v_booking.open_time_pricing_snapshot->>'minimum_minutes')::integer, 0),
      v_room.open_time_minimum_minutes,
      30
    )
  );

  v_billable_minutes := GREATEST(
    v_minimum,
    CEIL(v_elapsed_minutes::numeric / v_rounding::numeric)::integer * v_rounding
  );

  v_hourly_rate := COALESCE(
    NULLIF((v_booking.open_time_pricing_snapshot->>'hourly_rate')::numeric, 0),
    NULLIF((v_booking.open_time_pricing_snapshot->>'custom_hourly_rate')::numeric, 0),
    NULLIF(v_room.open_time_custom_hourly_rate, 0),
    NULLIF(v_lounge_rate, 0)
  );

  IF v_hourly_rate IS NULL OR v_hourly_rate <= 0 THEN
    RAISE EXCEPTION 'OPEN_TIME_RATE_NOT_SET' USING ERRCODE = '55000';
  END IF;

  SELECT COALESCE(sum(COALESCE(bi.total_price, bi.unit_price * bi.quantity, 0)), 0)
  INTO v_extras_total
  FROM public.booking_items AS bi
  WHERE bi.booking_id = p_booking_id;

  v_room_total := ROUND((v_hourly_rate * v_billable_minutes::numeric / 60.0), 2);
  v_running_total := ROUND(v_room_total + COALESCE(v_extras_total, 0), 2);

  v_overdue_threshold := COALESCE(
    NULLIF((v_booking.open_time_pricing_snapshot->>'max_minutes')::integer, 0),
    NULLIF(v_room.open_time_max_minutes, 0),
    720
  );
  v_is_overdue := v_booking.status = 'in_progress'::public.booking_status
    AND v_elapsed_minutes > v_overdue_threshold;

  RETURN jsonb_build_object(
    'booking_id', p_booking_id,
    'server_now_utc', v_now,
    'started_at_utc', v_started_at,
    'elapsed_minutes', v_elapsed_minutes,
    'billable_minutes', v_billable_minutes,
    'minimum_minutes', v_minimum,
    'rounding_minutes', v_rounding,
    'hourly_rate', v_hourly_rate,
    'room_total', v_room_total,
    'extras_total', ROUND(COALESCE(v_extras_total, 0), 2),
    'running_total', v_running_total,
    'is_overdue', v_is_overdue
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.get_open_time_running_quote(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_open_time_running_quote(uuid)
  TO authenticated, service_role, supabase_auth_admin;

-- 4. Customer RPC to start an open-time booking (no upfront charge; uses lounge owner's rate).
CREATE OR REPLACE FUNCTION public.create_my_open_time_booking(
  p_room_id uuid,
  p_play_mode text DEFAULT 'single'
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_room public.rooms%ROWTYPE;
  v_lounge_rate numeric;
  v_lounge_tz text;
  v_hourly_rate numeric;
  v_play_mode text := lower(COALESCE(NULLIF(btrim(p_play_mode), ''), 'single'));
  v_started_at timestamptz := now();
  v_local_started_at timestamp;
  v_next_booking_start timestamp;
  v_must_end_by timestamp;
  v_user_name text;
  v_user_phone text;
  v_booking_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF v_play_mode NOT IN ('single', 'multi') THEN
    RAISE EXCEPTION 'Invalid play mode' USING ERRCODE = '22023';
  END IF;

  SELECT r.*
  INTO v_room
  FROM public.rooms AS r
  WHERE r.id = p_room_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Room not found' USING ERRCODE = '22023';
  END IF;

  SELECT l.open_time_hourly_rate, COALESCE(NULLIF(l.timezone, ''), 'Africa/Cairo')
  INTO v_lounge_rate, v_lounge_tz
  FROM public.lounges AS l
  WHERE l.id = v_room.lounge_id;

  v_hourly_rate := COALESCE(
    NULLIF(v_room.open_time_custom_hourly_rate, 0),
    NULLIF(v_lounge_rate, 0)
  );

  IF v_hourly_rate IS NULL OR v_hourly_rate <= 0 THEN
    RAISE EXCEPTION 'OPEN_TIME_RATE_NOT_SET' USING ERRCODE = '55000';
  END IF;

  IF COALESCE(v_room.status::text, 'available') = 'maintenance'
     OR COALESCE(v_room.is_available, true) IS FALSE THEN
    RAISE EXCEPTION 'Room is not available' USING ERRCODE = '55000';
  END IF;

  IF EXISTS (
    SELECT 1
    FROM public.bookings AS b
    WHERE b.room_id = p_room_id
      AND b.status = 'in_progress'::public.booking_status
  ) THEN
    RAISE EXCEPTION 'Room already has an active session' USING ERRCODE = '55000';
  END IF;

  v_local_started_at := v_started_at AT TIME ZONE v_lounge_tz;

  SELECT min(b.date::date + b.start_time::time)
  INTO v_next_booking_start
  FROM public.bookings AS b
  WHERE b.room_id = p_room_id
    AND b.status IN (
      'pending'::public.booking_status,
      'upcoming'::public.booking_status
    )
    AND (b.date::date + b.start_time::time) > v_local_started_at;

  IF v_next_booking_start IS NOT NULL THEN
    v_must_end_by :=
      v_next_booking_start
      - make_interval(mins => COALESCE(v_room.open_time_buffer_before_booking_minutes, 15));

    IF v_must_end_by <= v_local_started_at THEN
      RAISE EXCEPTION 'NEXT_BOOKING_TOO_SOON' USING ERRCODE = '55000';
    END IF;
  END IF;

  SELECT p.full_name, p.phone
  INTO v_user_name, v_user_phone
  FROM public.profiles AS p
  WHERE p.id = v_user_id;

  INSERT INTO public.bookings (
    user_id,
    lounge_id,
    room_id,
    room_name,
    user_name,
    user_phone,
    date,
    start_time,
    end_time,
    duration_minutes,
    status,
    payment_status,
    payment_method,
    play_mode,
    room_price,
    total_price,
    is_open_time,
    open_time_started_at,
    open_time_pricing_snapshot,
    created_at,
    updated_at
  )
  VALUES (
    v_user_id,
    v_room.lounge_id,
    v_room.id,
    COALESCE(NULLIF(v_room.name_ar, ''), NULLIF(v_room.name_en, ''), v_room.name),
    COALESCE(NULLIF(btrim(v_user_name), ''), 'Customer'),
    NULLIF(btrim(v_user_phone), ''),
    v_local_started_at::date,
    to_char(v_local_started_at, 'HH24:MI:SS'),
    to_char(v_local_started_at, 'HH24:MI:SS'),
    0,
    'in_progress'::public.booking_status,
    'unpaid',
    'cash',
    v_play_mode,
    0,
    0,
    true,
    v_started_at,
    jsonb_build_object(
      'pricing_mode', 'lounge_open_time_rate',
      'hourly_rate', v_hourly_rate,
      'minimum_minutes', COALESCE(v_room.open_time_minimum_minutes, 30),
      'rounding_minutes', COALESCE(v_room.open_time_rounding_minutes, 15),
      'buffer_before_booking_minutes', COALESCE(v_room.open_time_buffer_before_booking_minutes, 15),
      'must_end_by', v_must_end_by
    ),
    now(),
    now()
  )
  RETURNING id INTO v_booking_id;

  UPDATE public.rooms
  SET status = 'occupied',
      is_available = false,
      updated_at = now()
  WHERE id = v_room.id;

  RETURN jsonb_build_object(
    'success', true,
    'booking_id', v_booking_id,
    'room_id', v_room.id,
    'lounge_id', v_room.lounge_id,
    'hourly_rate', v_hourly_rate,
    'started_at', v_started_at,
    'must_end_by', v_must_end_by
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.create_my_open_time_booking(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_my_open_time_booking(uuid, text)
  TO authenticated, service_role, supabase_auth_admin;

-- 5. Include server-computed open_time_quote in get_active_session_details(uuid).
CREATE OR REPLACE FUNCTION public.get_active_session_details(p_booking_id uuid)
 RETURNS json
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
BEGIN
  IF auth.uid() IS NULL OR NOT EXISTS (
    SELECT 1
    FROM public.bookings b
    WHERE b.id = p_booking_id
      AND (
        b.user_id = auth.uid()
        OR private.is_lounge_member(b.lounge_id)
        OR public.is_super_admin()
      )
  ) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  RETURN (
    SELECT json_build_object(
      'server_now_utc', statement_timestamp(),
      'scheduled_start_utc', (b.date + b.start_time) AT TIME ZONE COALESCE(NULLIF(b.cashier_booking_timezone, ''), NULLIF(l.timezone, ''), 'Africa/Cairo'),
      'scheduled_end_utc', ((b.date + b.end_time) + CASE WHEN b.end_time <= b.start_time THEN interval '1 day' ELSE interval '0 day' END) AT TIME ZONE COALESCE(NULLIF(b.cashier_booking_timezone, ''), NULLIF(l.timezone, ''), 'Africa/Cairo'),
      'open_time_quote', CASE
        WHEN COALESCE(b.is_open_time, false) THEN public.get_open_time_running_quote(b.id)
        ELSE NULL
      END,
      'booking', b,
      'lounge', l,
      'room', r,
      'items', COALESCE((
        SELECT json_agg(
          json_build_object(
            'id', bi.id,
            'booking_id', bi.booking_id,
            'product_id', bi.product_id,
            'extra_id', bi.extra_id,
            'name', COALESCE(NULLIF(bi.name, ''), e.name_ar, e.name_en, e.name, 'صنف'),
            'quantity', bi.quantity,
            'unit_price', bi.unit_price,
            'total_price', bi.total_price,
            'status', bi.status,
            'note', bi.note,
            'is_attended', bi.is_attended,
            'created_at', bi.created_at
          ) ORDER BY bi.created_at
        )
        FROM public.booking_items bi
        LEFT JOIN public.extras e ON e.id = COALESCE(bi.extra_id, bi.product_id)
        WHERE bi.booking_id = b.id
      ), '[]'::json),
      'canteen_orders', COALESCE((
        SELECT json_agg(
          json_build_object(
            'id', co.id,
            'status', co.status,
            'total_price', co.total_price,
            'note', co.note,
            'created_at', co.created_at,
            'items', COALESCE((
              SELECT jsonb_agg(
                jsonb_build_object(
                  'extra_id', x.value->>'extra_id',
                  'name', COALESCE(e2.name_ar, e2.name_en, e2.name, x.value->>'name', 'صنف'),
                  'quantity', COALESCE((x.value->>'quantity')::integer, 1),
                  'unit_price', COALESCE((x.value->>'price')::numeric, e2.price, 0),
                  'total_price', COALESCE((x.value->>'price')::numeric, e2.price, 0) * COALESCE((x.value->>'quantity')::integer, 1)
                )
              )
              FROM jsonb_array_elements(COALESCE(co.items, '[]'::jsonb)) AS x(value)
              LEFT JOIN public.extras e2 ON e2.id::text = x.value->>'extra_id'
            ), '[]'::jsonb)
          ) ORDER BY co.created_at
        )
        FROM public.canteen_orders co
        WHERE co.booking_id = b.id
      ), '[]'::json)
    )
    FROM public.bookings b
    LEFT JOIN public.lounges l ON l.id = b.lounge_id
    LEFT JOIN public.rooms r ON r.id = b.room_id
    WHERE b.id = p_booking_id
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.get_active_session_details(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_active_session_details(uuid) TO authenticated, service_role;

-- 6. Harden complete_open_time_session(uuid):
--    - Computes final amount via get_open_time_running_quote (no max-duration block; overdue is flagged).
--    - Refuses to close if computed amount is NULL or <= 0 (OPEN_TIME_AMOUNT_NOT_COMPUTED).
--    - Creates/updates payment record so payment path matches fixed bookings once closed.
CREATE OR REPLACE FUNCTION public.complete_open_time_session(
  p_booking_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_booking public.bookings%ROWTYPE;
  v_ended_at timestamptz := now();
  v_quote jsonb;
  v_elapsed_minutes integer;
  v_billable_minutes integer;
  v_hourly_rate numeric;
  v_room_total numeric;
  v_extras_total numeric;
  v_final_total numeric;
  v_is_overdue boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  SELECT b.*
  INTO v_booking
  FROM public.bookings AS b
  WHERE b.id = p_booking_id
    AND b.is_open_time IS TRUE
    AND b.status = 'in_progress'::public.booking_status
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Active open time session not found' USING ERRCODE = '22023';
  END IF;

  IF NOT private.can_operate_playspot_lounge(v_booking.lounge_id) THEN
    RAISE EXCEPTION 'Not authorized for this lounge' USING ERRCODE = '42501';
  END IF;

  v_quote := public.get_open_time_running_quote(p_booking_id);
  v_elapsed_minutes := (v_quote->>'elapsed_minutes')::integer;
  v_billable_minutes := (v_quote->>'billable_minutes')::integer;
  v_hourly_rate := (v_quote->>'hourly_rate')::numeric;
  v_room_total := (v_quote->>'room_total')::numeric;
  v_extras_total := COALESCE((v_quote->>'extras_total')::numeric, 0);
  v_final_total := (v_quote->>'running_total')::numeric;
  v_is_overdue := COALESCE((v_quote->>'is_overdue')::boolean, false);

  IF v_hourly_rate IS NULL
     OR v_hourly_rate <= 0
     OR v_room_total IS NULL
     OR v_room_total <= 0
     OR v_final_total IS NULL
     OR v_final_total <= 0 THEN
    RAISE EXCEPTION 'OPEN_TIME_AMOUNT_NOT_COMPUTED' USING ERRCODE = '55000';
  END IF;

  UPDATE public.bookings
  SET status = 'completed'::public.booking_status,
      open_time_ended_at = v_ended_at,
      duration_minutes = v_billable_minutes,
      end_time = to_char(v_ended_at AT TIME ZONE 'Africa/Cairo', 'HH24:MI:SS'),
      room_price = v_room_total,
      total_price = v_final_total,
      payment_status = 'paid',
      open_time_pricing_snapshot = COALESCE(open_time_pricing_snapshot, '{}'::jsonb)
        || jsonb_build_object(
          'ended_at', v_ended_at,
          'elapsed_minutes', v_elapsed_minutes,
          'billable_minutes', v_billable_minutes,
          'hourly_rate', v_hourly_rate,
          'room_total', v_room_total,
          'extras_total', v_extras_total,
          'final_total', v_final_total,
          'is_overdue', v_is_overdue
        ),
      updated_at = now()
  WHERE id = p_booking_id;

  INSERT INTO public.payments (
    booking_id,
    lounge_id,
    user_id,
    amount,
    method,
    status,
    verified_at,
    verified_by,
    created_at,
    updated_at
  )
  VALUES (
    p_booking_id,
    v_booking.lounge_id,
    v_booking.user_id,
    v_final_total,
    COALESCE(NULLIF(v_booking.payment_method, ''), 'cash'),
    'paid',
    v_ended_at,
    auth.uid(),
    now(),
    now()
  )
  ON CONFLICT DO NOTHING;

  UPDATE public.rooms
  SET status = 'available',
      is_available = true,
      updated_at = now()
  WHERE id = v_booking.room_id;

  RETURN jsonb_build_object(
    'success', true,
    'booking_id', p_booking_id,
    'elapsed_minutes', v_elapsed_minutes,
    'billable_minutes', v_billable_minutes,
    'hourly_rate', v_hourly_rate,
    'room_total', v_room_total,
    'extras_total', v_extras_total,
    'final_total', v_final_total,
    'is_overdue', v_is_overdue
  );
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.complete_open_time_session(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.complete_open_time_session(uuid)
  TO authenticated, service_role, supabase_auth_admin;

COMMIT;
