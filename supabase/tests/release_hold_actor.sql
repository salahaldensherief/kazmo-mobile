BEGIN;
DO $test$
DECLARE
  u uuid := gen_random_uuid();
  l uuid := gen_random_uuid();
  r uuid := gen_random_uuid();
  h uuid := gen_random_uuid();
  t timestamp := current_date + 3 + time '14:00';
  result jsonb;
  b public.bookings%rowtype;
BEGIN
  PERFORM set_config('request.jwt.claim.sub',u::text,true);
  INSERT INTO auth.users(id,email) VALUES(u,u::text||'@example.invalid');
  INSERT INTO public.profiles(id,full_name) VALUES(u,'Test') ON CONFLICT DO NOTHING;
  INSERT INTO public.lounges(id,name,status,is_active,vodafone_cash_number,require_deposit_for_future,future_deposit_percentage)
    VALUES(l,'Fixture','active',true,'01000000000',true,20);
  INSERT INTO public.shifts(lounge_id,status) VALUES(l,'open');
  INSERT INTO public.rooms(id,name,lounge_id,hourly_rate_single,status,is_available,is_active)
    VALUES(r,'Fixture',l,100,'available',true,true);
  UPDATE auth.users SET banned_until=now()+interval '1 day' WHERE id=u;
  BEGIN
    PERFORM public.acquire_booking_hold(ARRAY[r],t,t+interval '1 hour');
    RAISE EXCEPTION 'banned account acquired hold';
  EXCEPTION WHEN insufficient_privilege THEN
    IF SQLERRM <> 'Active account required' THEN RAISE; END IF;
  END;
  UPDATE auth.users SET banned_until=null,deleted_at=now() WHERE id=u;
  BEGIN
    PERFORM public.acquire_booking_hold(ARRAY[r],t,t+interval '1 hour');
    RAISE EXCEPTION 'deleted account acquired hold';
  EXCEPTION WHEN insufficient_privilege THEN
    IF SQLERRM <> 'Active account required' THEN RAISE; END IF;
  END;
  UPDATE auth.users SET deleted_at=null WHERE id=u;
  PERFORM public.acquire_booking_hold(ARRAY[r],t,t+interval '1 hour');
END $test$;
ROLLBACK;
