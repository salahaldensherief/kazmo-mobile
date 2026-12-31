-- Dedicated playspot-review-20261215 synthetic fixture only. Run with psql.
\set ON_ERROR_STOP on
BEGIN;
DO $$
BEGIN
  IF NOT EXISTS (SELECT FROM private.local_development_environment WHERE environment='synthetic-only-v1') THEN
    RAISE EXCEPTION 'Synthetic review stack required';
  END IF;
END $$;
SET LOCAL ROLE authenticated;
SET LOCAL request.jwt.claim.sub='b4cf216a-30a1-4a5e-8783-e1a1891e6463';
CREATE TEMP TABLE before_live ON COMMIT DROP AS
SELECT item FROM jsonb_array_elements(public.get_live_bookings_with_items('0d67a040-798d-4248-a7c8-61b4f1243c39')) item;
RESET ROLE;
\ir ../../migrations/20261229114607_fix_get_live_bookings_with_items_time_cast.sql
\ir ../../migrations/20261229153000_restore_live_booking_contract.sql
SET LOCAL ROLE authenticated;
DO $$
DECLARE
  rows_now jsonb := public.get_live_bookings_with_items('0d67a040-798d-4248-a7c8-61b4f1243c39');
BEGIN
  IF jsonb_array_length(rows_now) = 0 OR jsonb_array_length(rows_now) <> (SELECT count(*) FROM before_live)
     OR EXISTS (SELECT item - 'server_now_utc' FROM before_live
                EXCEPT ALL SELECT value - 'server_now_utc' FROM jsonb_array_elements(rows_now))
     OR EXISTS (SELECT FROM jsonb_array_elements(rows_now) r WHERE r->>'server_now_utc' IS NULL) THEN
    RAISE EXCEPTION 'Live booking payload drift';
  END IF;
  IF has_function_privilege('anon','public.get_live_bookings_with_items(uuid)','EXECUTE') THEN
    RAISE EXCEPTION 'Unexpected anonymous execution';
  END IF;
  BEGIN
    PERFORM public.get_live_bookings_with_items('3d494eba-442a-4cf4-aee4-9389d917a88f');
    RAISE EXCEPTION 'Foreign branch accepted';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
END $$;
RESET ROLE;
UPDATE public.bookings SET start_time='23:30', end_time='00:30'
WHERE id='93274c69-a5b9-47b0-ad0c-45f2d0d740b3';
SET LOCAL ROLE authenticated;
DO $$
DECLARE
  item jsonb;
BEGIN
  SELECT value INTO STRICT item FROM jsonb_array_elements(
    public.get_live_bookings_with_items('0d67a040-798d-4248-a7c8-61b4f1243c39')
  ) WHERE value->>'id' = '93274c69-a5b9-47b0-ad0c-45f2d0d740b3';
  IF (item->>'scheduled_start_utc')::timestamptz IS DISTINCT FROM timestamptz '2026-11-01 21:30+00'
     OR (item->>'scheduled_end_utc')::timestamptz IS DISTINCT FROM timestamptz '2026-11-01 22:30+00' THEN
    RAISE EXCEPTION 'Overnight Cairo timing failed';
  END IF;
END $$;
RESET ROLE;
UPDATE auth.users SET banned_until=now()+interval '1 hour'
WHERE id='b4cf216a-30a1-4a5e-8783-e1a1891e6463';
SET LOCAL ROLE authenticated;
DO $$
BEGIN
  PERFORM public.get_live_bookings_with_items('0d67a040-798d-4248-a7c8-61b4f1243c39');
  RAISE EXCEPTION 'Banned cashier accepted';
EXCEPTION WHEN insufficient_privilege THEN NULL;
END $$;
ROLLBACK;
