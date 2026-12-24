-- ============================================================================
-- Block 3: Minimum booking lead time (60 minutes)
--
-- Rule:
--   A player's scheduled booking start time must be at least 60 minutes after
--   the lounge's current venue time. Enforced on the server even if the client
--   or checkout RPC is bypassed. Holds and hold expiry are unchanged.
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
  v_min_allowed_start timestamp without time zone;
BEGIN
  -- Walk-in counter bookings (user_id IS NULL) and live open-time sessions
  -- start immediately at the venue and are not advance bookings.
  IF NEW.user_id IS NULL OR COALESCE(NEW.is_open_time, false) IS TRUE THEN
    RETURN NEW;
  END IF;

  IF NEW.date IS NULL OR COALESCE(NEW.start_time, NEW.start_at) IS NULL THEN
    RETURN NEW;
  END IF;

  SELECT COALESCE(NULLIF(pg_catalog.btrim(l.timezone), ''), 'Africa/Cairo')
  INTO v_lounge_tz
  FROM public.lounges l
  WHERE l.id = NEW.lounge_id;

  v_lounge_tz := COALESCE(v_lounge_tz, 'Africa/Cairo');
  v_local_now := now() AT TIME ZONE v_lounge_tz;
  v_booking_start := NEW.date + COALESCE(NEW.start_time, NEW.start_at);

  IF v_booking_start <= v_local_now THEN
    RAISE EXCEPTION 'BOOKING_START_IN_PAST'
      USING ERRCODE = '22023',
            DETAIL = jsonb_build_object('code', 'BOOKING_START_IN_PAST')::text;
  END IF;

  v_min_allowed_start := v_local_now + pg_catalog.make_interval(mins => v_min_lead_minutes);
  IF v_booking_start < v_min_allowed_start THEN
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
  BEFORE INSERT
  ON public.bookings
  FOR EACH ROW
  EXECUTE FUNCTION public.enforce_minimum_booking_lead_time();
