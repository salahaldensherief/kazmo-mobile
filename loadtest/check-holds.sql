-- Rollback-only check on seed actors. No JWTs or PII leave the database.
BEGIN;
DO $check$
DECLARE
  actor uuid;
  room uuid := '00000000-0000-4000-8000-000000000170';
  starts timestamp := (now() AT TIME ZONE 'Africa/Cairo')::date + 11 + time '10:00';
  first_hold jsonb;
  second_hold jsonb;
BEGIN
  IF current_setting('playspot.local_dev_marker', true) IS DISTINCT FROM '1'
    OR current_setting('loadtest.fixture') NOT IN ('kazmo-loadtest-20261229', 'kazmo-loadtest-20261229-b')
  THEN RAISE EXCEPTION 'Only local fixtures'; END IF;
  SELECT id INTO STRICT actor FROM auth.users
  WHERE email='vu204@kazmo-loadtest.test'
    AND raw_app_meta_data->>'fixture'=current_setting('loadtest.fixture');
  PERFORM set_config('request.jwt.claim.sub', actor::text, true);
  SET LOCAL ROLE authenticated;
  first_hold := public.acquire_booking_hold(ARRAY[room],starts,starts+interval '1 hour',5);
  second_hold := public.acquire_booking_hold(ARRAY[room],starts+interval '2 hours',starts+interval '3 hours',5);
  IF first_hold->>'hold_token' IS NULL OR second_hold->>'hold_token' IS NULL THEN
    RAISE EXCEPTION 'Expected two accepted holds';
  END IF;
  BEGIN
    PERFORM public.quote_my_booking_checkout((first_hold->>'hold_token')::uuid,
      jsonb_build_array(jsonb_build_object('room_id',room,'play_mode','single','extra_controllers',0)),
      '[]'::jsonb,NULL);
    RAISE EXCEPTION 'Old hold still quotable';
  EXCEPTION WHEN OTHERS THEN
    IF SQLERRM <> 'BOOKING_HOLD_EXPIRED' THEN RAISE; END IF;
  END;
END $check$;
SELECT 'Old hold invalidated by same actor';
ROLLBACK;
