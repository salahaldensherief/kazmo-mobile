-- Requires the existing Open Time, booking holds and active actor contracts.
BEGIN;
SET LOCAL lock_timeout = '5s';

-- Refuse to install a standalone writer on an older backend.
DO $guard$
BEGIN
  IF to_regprocedure('public.create_my_open_time_booking(uuid,text)') IS NULL
     OR to_regprocedure('private.require_active_booking_actor()') IS NULL
     OR to_regclass('public.booking_holds') IS NULL THEN
    RAISE EXCEPTION 'OPEN_TIME_PREREQUISITES_MISSING';
  END IF;
END;
$guard$;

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
  v_user_id uuid := private.require_active_booking_actor();
  v_room public.rooms%ROWTYPE;
  v_lounge_rate numeric;
  v_lounge_tz text;
  v_hourly_rate numeric;
  v_play_mode text := lower(COALESCE(NULLIF(btrim(p_play_mode), ''), 'single'));
  v_started_at timestamptz;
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

  -- Match acquire_booking_hold lock ordering before taking the room row lock.
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtextextended(p_room_id::text, 0));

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
  WHERE l.id = v_room.lounge_id AND l.allow_open_time_sessions IS TRUE
    AND l.status = 'active' AND l.is_active IS TRUE
  FOR SHARE;

  IF NOT FOUND OR v_room.open_time_enabled IS NOT TRUE THEN
    RAISE EXCEPTION 'OPEN_TIME_DISABLED' USING ERRCODE = '55000';
  END IF;
  v_started_at := clock_timestamp();

  v_hourly_rate := COALESCE(
    NULLIF(v_room.open_time_custom_hourly_rate, 0),
    NULLIF(v_lounge_rate, 0)
  );

  IF v_hourly_rate IS NULL OR v_hourly_rate <= 0 OR v_hourly_rate >= 'Infinity'::numeric THEN
    RAISE EXCEPTION 'OPEN_TIME_RATE_NOT_SET' USING ERRCODE = '55000';
  END IF;

  IF v_room.status::text IN ('maintenance', 'occupied', 'deleted')
     OR v_room.is_active IS FALSE
     OR v_room.is_available IS NOT TRUE THEN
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

  IF EXISTS (
    SELECT 1 FROM public.bookings AS b
    WHERE b.room_id = p_room_id
      AND b.status IN ('pending', 'upcoming')
      AND (b.status <> 'pending' OR b.expires_at IS NULL OR b.expires_at > v_started_at)
      AND b.booking_period @> v_local_started_at
  ) THEN
    RAISE EXCEPTION 'ROOM_ALREADY_BOOKED' USING ERRCODE = '55000';
  END IF;

  -- An open session has no fixed end. Include outstanding holds in the cutoff.
  IF EXISTS (
    SELECT 1 FROM public.booking_holds AS h
    WHERE h.room_id = p_room_id AND h.released_at IS NULL
      AND h.expires_at > v_started_at
      AND h.start_at <= v_local_started_at AND h.end_at > v_local_started_at
  ) THEN
    RAISE EXCEPTION 'ROOM_HELD' USING ERRCODE = '55000';
  END IF;

  SELECT min(b.date::date + b.start_time::time)
  INTO v_next_booking_start
  FROM public.bookings AS b
  WHERE b.room_id = p_room_id
    AND b.status IN (
      'pending'::public.booking_status,
      'upcoming'::public.booking_status
    )
    AND (b.status <> 'pending' OR b.expires_at IS NULL OR b.expires_at > v_started_at)
    AND (b.date::date + b.start_time::time) > v_local_started_at;

  SELECT least(v_next_booking_start, min(h.start_at))
  INTO v_next_booking_start
  FROM public.booking_holds AS h
  WHERE h.room_id = p_room_id AND h.released_at IS NULL
    AND h.expires_at > v_started_at AND h.start_at > v_local_started_at;

  IF v_next_booking_start IS NOT NULL THEN
    v_must_end_by :=
      v_next_booking_start
      - make_interval(mins => greatest(0, COALESCE(v_room.open_time_buffer_before_booking_minutes, 15)));

    IF v_must_end_by < v_local_started_at + make_interval(mins => greatest(1, COALESCE(v_room.open_time_minimum_minutes, 30))) THEN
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

COMMIT;
