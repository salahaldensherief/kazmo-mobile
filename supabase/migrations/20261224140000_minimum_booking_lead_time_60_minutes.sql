-- ============================================================================
-- Block 3: Minimum booking lead time (60 minutes)
--
-- Rule:
--   A player's scheduled booking start time must be at least 60 minutes after
--   the lounge's current venue time.
--
-- Where it is enforced:
--   1. `acquire_booking_hold` — the moment a player holds a slot. A slot inside
--      the 60-minute window is refused before any payment happens.
--   2. `enforce_minimum_booking_lead_time` trigger on `bookings` — covers
--      direct INSERTs that bypass the hold path and any UPDATE that moves the
--      start time earlier. INSERTs backed by a live, validly acquired hold are
--      NOT re-checked, so a slot that was inside the allowed window when it
--      was held is never rejected later because time passed while paying.
--   3. Staff-created bookings for a registered customer (caller has
--      bookings_create / bookings.manage permission, or super admin) are
--      exempt.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.minimum_booking_lead_time_minutes()
RETURNS integer
LANGUAGE sql
IMMUTABLE
SET search_path TO ''
AS $function$
  SELECT 60;
$function$;

REVOKE ALL ON FUNCTION public.minimum_booking_lead_time_minutes() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.minimum_booking_lead_time_minutes() TO anon, authenticated, service_role;

-- ----------------------------------------------------------------------------
-- acquire_booking_hold — current definition is 20261206130100 (M-04/M-05/M-12).
-- Adds only the minimum lead-time refusal after the existing past guard.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.acquire_booking_hold(
  p_room_ids uuid[],
  p_start_at timestamp without time zone,
  p_end_at timestamp without time zone,
  p_hold_minutes integer DEFAULT 10
)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_room_ids uuid[];
  v_room_id uuid;
  v_room_count integer;
  v_found_count integer;
  v_lounge_count integer;
  v_lounge_id uuid;
  v_lounge public.lounges%ROWTYPE;
  v_has_open_shift boolean;
  v_is_future boolean;
  v_tz text := 'Africa/Cairo';
  v_local_now timestamp without time zone;
  v_hold_token uuid := gen_random_uuid();
  v_expires_at timestamptz;
  v_is_request_only boolean := false;
  v_min_lead_minutes integer := public.minimum_booking_lead_time_minutes();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;

  IF p_start_at IS NULL OR p_end_at IS NULL OR p_end_at <= p_start_at THEN
    RAISE EXCEPTION 'Invalid booking hold range' USING ERRCODE = '22023';
  END IF;

  IF p_end_at - p_start_at > interval '24 hours' THEN
    RAISE EXCEPTION 'Booking hold range is too long' USING ERRCODE = '22023';
  END IF;

  IF p_room_ids IS NULL OR cardinality(p_room_ids) = 0 THEN
    RAISE EXCEPTION 'At least one room is required' USING ERRCODE = '22023';
  END IF;

  SELECT array_agg(room_id ORDER BY room_id), count(*)
  INTO v_room_ids, v_room_count
  FROM (
    SELECT DISTINCT unnest(p_room_ids) AS room_id
  ) AS requested_rooms;

  IF v_room_count > 20 THEN
    RAISE EXCEPTION 'Too many rooms requested' USING ERRCODE = '22023';
  END IF;

  -- Advisory lock on requested rooms + caller's existing live-held rooms
  -- in deterministic ascending room_id order to prevent deadlocks when releasing
  -- prior holds on acquisition.
  FOR v_room_id IN
    SELECT DISTINCT room_id
    FROM (
      SELECT unnest(v_room_ids) AS room_id
      UNION
      SELECT h.room_id
      FROM public.booking_holds AS h
      WHERE h.user_id = v_user_id
        AND h.released_at IS NULL
        AND h.expires_at > now()
    ) AS locked_rooms
    ORDER BY 1
  LOOP
    PERFORM pg_catalog.pg_advisory_xact_lock(
      pg_catalog.hashtextextended(v_room_id::text, 0)
    );
  END LOOP;

  SELECT
    count(*),
    count(DISTINCT r.lounge_id),
    (array_agg(r.lounge_id ORDER BY r.lounge_id))[1]
  INTO v_found_count, v_lounge_count, v_lounge_id
  FROM public.rooms AS r
  WHERE r.id = ANY(v_room_ids)
    AND r.is_active IS TRUE
    -- Occupancy is temporal; administrative disablement still rejects.
    AND (r.is_available IS TRUE OR r.status = 'occupied')
    AND COALESCE(r.status, '') NOT IN ('maintenance', 'deleted');

  IF v_found_count <> v_room_count THEN
    RAISE EXCEPTION 'One or more rooms are unavailable' USING ERRCODE = '23514';
  END IF;

  IF v_lounge_count <> 1 THEN
    RAISE EXCEPTION 'All held rooms must belong to the same lounge' USING ERRCODE = '22023';
  END IF;

  SELECT l.* INTO v_lounge FROM public.lounges l WHERE l.id = v_lounge_id;

  IF COALESCE(v_lounge.is_active, false) IS FALSE THEN
    RAISE EXCEPTION 'Lounge is not active' USING ERRCODE = '55000';
  END IF;

  v_tz := COALESCE(NULLIF(btrim(v_lounge.timezone), ''), 'Africa/Cairo');
  v_local_now := now() AT TIME ZONE v_tz;

  -- M-05: Reject past start times in the lounge timezone
  IF p_start_at <= v_local_now THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_code', 'BOOKING_START_IN_PAST',
      'message', 'Selected time has already passed'
    );
  END IF;

  -- Block 3: minimum 60-minute lead time, checked when the slot is held.
  IF p_start_at < v_local_now + pg_catalog.make_interval(mins => v_min_lead_minutes) THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_code', 'BOOKING_LEAD_TIME_TOO_SHORT',
      'minimum_lead_time_minutes', v_min_lead_minutes,
      'message', 'Selected time is within the minimum booking lead time'
    );
  END IF;

  -- Determine if this is a future request
  v_is_future := (p_start_at::date > v_local_now::date)
                 OR (p_start_at > (v_local_now + interval '2 hours'));

  SELECT EXISTS (
    SELECT 1 FROM public.shifts s
    WHERE s.lounge_id = v_lounge_id
      AND s.status = 'open'
      AND s.closed_at IS NULL
  ) INTO v_has_open_shift;

  -- Shift & Future booking policy evaluations
  IF NOT v_has_open_shift THEN
    IF NOT v_is_future THEN
      RAISE EXCEPTION 'Lounge currently has no active shift open for immediate walk-ins'
        USING ERRCODE = '55000';
    END IF;

    IF COALESCE(v_lounge.allow_future_bookings, true) IS FALSE THEN
      RAISE EXCEPTION 'Future bookings are disabled for this lounge' USING ERRCODE = '55000';
    END IF;

    IF COALESCE(v_lounge.allow_request_without_shift, true) IS FALSE THEN
      RAISE EXCEPTION 'Lounge does not accept requests while shifts are closed' USING ERRCODE = '55000';
    END IF;

    v_is_request_only := true;
  END IF;

  -- Check advance days limit
  IF v_is_future AND (p_start_at::date - v_local_now::date) > COALESCE(v_lounge.future_booking_max_days_advance, 14) THEN
    RAISE EXCEPTION 'Requested date exceeds lounge advance booking limit of % days',
      v_lounge.future_booking_max_days_advance USING ERRCODE = '22023';
  END IF;

  -- Check operating hours against operational day
  IF v_lounge.opening_time IS NOT NULL AND v_lounge.closing_time IS NOT NULL THEN
    IF v_lounge.closing_time <= v_lounge.opening_time THEN
      -- Overnight hours: valid if after opening or before closing
      IF NOT (p_start_at::time >= v_lounge.opening_time OR p_start_at::time < v_lounge.closing_time) THEN
        RAISE EXCEPTION 'Selected range is outside lounge working hours' USING ERRCODE = '22023';
      END IF;
    ELSE
      IF p_start_at::time < v_lounge.opening_time OR p_end_at::time > v_lounge.closing_time THEN
        RAISE EXCEPTION 'Selected range is outside lounge working hours' USING ERRCODE = '22023';
      END IF;
    END IF;
  END IF;

  -- M-04: Conflict check matching bookings_room_booking_period_excl
  -- (cashier_capacity_period, every status except cancelled/rejected)
  IF EXISTS (
    SELECT 1
    FROM public.bookings AS b
    WHERE b.room_id = ANY(v_room_ids)
      AND b.cashier_capacity_period IS NOT NULL
      AND b.status <> ALL (ARRAY['cancelled'::public.booking_status, 'rejected'::public.booking_status])
      AND b.cashier_capacity_period && pg_catalog.tsrange(p_start_at, p_end_at, '[)')
  ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_OVERLAP_CONFLICT',
      'message', 'Slot is already booked'
    );
  END IF;

  -- Conflict check against other user active holds
  IF EXISTS (
    SELECT 1
    FROM public.booking_holds AS h
    WHERE h.room_id = ANY(v_room_ids)
      AND h.user_id IS DISTINCT FROM v_user_id
      AND h.released_at IS NULL
      AND h.expires_at > now()
      AND pg_catalog.tsrange(h.start_at, h.end_at, '[)') && pg_catalog.tsrange(p_start_at, p_end_at, '[)')
  ) THEN
    RETURN jsonb_build_object(
      'success', false,
      'error_code', 'SLOT_HELD_BY_ANOTHER_USER',
      'message', 'Slot is temporarily held by another customer'
    );
  END IF;

  -- M-12: Release the caller's other live holds once the new hold is ready to
  -- be acquired (all involved rooms are already advisory-locked in ascending order).
  UPDATE public.booking_holds
  SET released_at = now()
  WHERE user_id = v_user_id
    AND released_at IS NULL
    AND expires_at > now();

  v_expires_at := now() + make_interval(mins => LEAST(GREATEST(p_hold_minutes, 3), 30));

  INSERT INTO public.booking_holds (
    hold_token, user_id, lounge_id, room_id, start_at, end_at, expires_at
  )
  SELECT
    v_hold_token, v_user_id, v_lounge_id, room_id, p_start_at, p_end_at, v_expires_at
  FROM unnest(v_room_ids) AS room_id;

  RETURN jsonb_build_object(
    'success', true,
    'hold_token', v_hold_token,
    'lounge_id', v_lounge_id,
    'room_ids', v_room_ids,
    'start_at', p_start_at,
    'end_at', p_end_at,
    'expires_at', v_expires_at,
    'is_request_only', v_is_request_only,
    'has_open_shift', v_has_open_shift
  );
END;
$function$;

REVOKE ALL ON FUNCTION public.acquire_booking_hold(uuid[], timestamp without time zone, timestamp without time zone, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.acquire_booking_hold(uuid[], timestamp without time zone, timestamp without time zone, integer) TO authenticated, service_role;

-- ----------------------------------------------------------------------------
-- enforce_minimum_booking_lead_time
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.enforce_minimum_booking_lead_time()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  v_min_lead_minutes CONSTANT integer := public.minimum_booking_lead_time_minutes();
  v_lounge_tz text;
  v_local_now timestamp without time zone;
  v_booking_start timestamp without time zone;
  v_old_start timestamp without time zone;
BEGIN
  -- Walk-in counter bookings (user_id IS NULL) and live open-time sessions
  -- start immediately at the venue and are not advance bookings.
  IF NEW.user_id IS NULL OR COALESCE(NEW.is_open_time, false) IS TRUE THEN
    RETURN NEW;
  END IF;

  -- Staff creating a booking for a registered customer are not bound by the
  -- player self-service lead-time rule.
  IF public.is_super_admin()
     OR public.has_lounge_permission(NEW.lounge_id, 'bookings_create')
     OR public.has_lounge_permission(NEW.lounge_id, 'bookings.manage') THEN
    RETURN NEW;
  END IF;

  IF NEW.date IS NULL OR COALESCE(NEW.start_time, NEW.start_at) IS NULL THEN
    RETURN NEW;
  END IF;

  v_booking_start := NEW.date + COALESCE(NEW.start_time, NEW.start_at);

  IF TG_OP = 'UPDATE' THEN
    v_old_start := OLD.date + COALESCE(OLD.start_time, OLD.start_at);
    -- Only a move to an earlier start time is re-checked.
    IF NEW.date IS NOT DISTINCT FROM OLD.date
       AND COALESCE(NEW.start_time, NEW.start_at) IS NOT DISTINCT FROM COALESCE(OLD.start_time, OLD.start_at) THEN
      RETURN NEW;
    END IF;
    IF v_booking_start >= v_old_start THEN
      RETURN NEW;
    END IF;
  END IF;

  -- A booking inserted from a live, validly acquired hold is not re-checked:
  -- the lead time was enforced when the hold was acquired, and time may have
  -- passed while the player completed payment.
  IF TG_OP = 'INSERT' AND EXISTS (
    SELECT 1
    FROM public.booking_holds h
    WHERE h.user_id = NEW.user_id
      AND h.room_id = NEW.room_id
      AND h.start_at = v_booking_start
      AND h.released_at IS NULL
      AND h.expires_at > now()
  ) THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(NULLIF(pg_catalog.btrim(l.timezone), ''), 'Africa/Cairo')
  INTO v_lounge_tz
  FROM public.lounges l
  WHERE l.id = NEW.lounge_id;

  v_lounge_tz := COALESCE(v_lounge_tz, 'Africa/Cairo');
  v_local_now := now() AT TIME ZONE v_lounge_tz;

  IF v_booking_start <= v_local_now THEN
    RAISE EXCEPTION 'BOOKING_START_IN_PAST'
      USING ERRCODE = '22023',
            DETAIL = jsonb_build_object('code', 'BOOKING_START_IN_PAST')::text;
  END IF;

  IF v_booking_start < v_local_now + pg_catalog.make_interval(mins => v_min_lead_minutes) THEN
    RAISE EXCEPTION 'BOOKING_LEAD_TIME_TOO_SHORT'
      USING ERRCODE = '22023',
            DETAIL = jsonb_build_object(
              'code', 'BOOKING_LEAD_TIME_TOO_SHORT',
              'minimum_lead_time_minutes', v_min_lead_minutes,
              'message_ar', 'يجب أن يكون موعد بداية الحجز بعد ساعة واحدة على الأقل من الوقت الحالي.'
            )::text;
  END IF;

  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_bookings_enforce_min_lead_time ON public.bookings;
CREATE TRIGGER trg_bookings_enforce_min_lead_time
  BEFORE INSERT OR UPDATE OF date, start_time, start_at
  ON public.bookings
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_minimum_booking_lead_time();
