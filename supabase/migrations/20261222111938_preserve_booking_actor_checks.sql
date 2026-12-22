-- Preserve the account check when replacing the hold writer. Do not replay
-- earlier migrations or change grants, existing holds, or pricing behavior.
BEGIN;
SET LOCAL lock_timeout = '5s';

DO $migration$
DECLARE
  v_function regprocedure;
  v_definition text;
  v_marker text;
  v_check constant text := $check$
  IF NOT EXISTS (
    SELECT 1 FROM auth.users AS u
    WHERE u.id = v_user_id AND u.deleted_at IS NULL
      AND (u.banned_until IS NULL OR u.banned_until <= now())
  ) THEN
    RAISE EXCEPTION 'Active account required' USING ERRCODE = '42501';
  END IF;
$check$;
BEGIN
  IF to_regprocedure('private.require_active_booking_actor()') IS NULL THEN
    RAISE EXCEPTION 'Missing booking actor prerequisite';
  END IF;

  FOREACH v_function IN ARRAY ARRAY[
    'public.acquire_booking_hold(uuid[],timestamp,timestamp,integer)'::regprocedure,
    'public.create_my_open_time_booking(uuid,text)'::regprocedure
  ] LOOP
    v_definition := replace(pg_get_functiondef(v_function), chr(13), '');
    IF v_function = 'public.acquire_booking_hold(uuid[],timestamp,timestamp,integer)'::regprocedure THEN
      IF position('BOOKING_START_IN_PAST' IN v_definition) = 0
         OR position('cashier_capacity_period' IN v_definition) = 0 THEN
        RAISE EXCEPTION 'Expected the December hold contract';
      END IF;
      v_definition := replace(v_definition, 'v_user_id uuid := auth.uid();',
        'v_user_id uuid := private.require_active_booking_actor();');
    ELSIF position('OPEN_TIME_DISABLED' IN v_definition) = 0 THEN
      RAISE EXCEPTION 'Expected the guarded Open Time contract';
    END IF;

    v_marker := $marker$  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '28000';
  END IF;$marker$;
    IF position('v_user_id uuid := private.require_active_booking_actor();' IN v_definition) = 0
       OR cardinality(string_to_array(v_definition, v_marker)) <> 2 THEN
      RAISE EXCEPTION 'Unexpected actor check in %', v_function;
    END IF;
    IF position(v_check IN v_definition) = 0 THEN
      EXECUTE replace(v_definition, v_marker, v_marker || v_check);
    END IF;
  END LOOP;
END;
$migration$;
COMMIT;
