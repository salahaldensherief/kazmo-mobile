BEGIN;
DO $test$
DECLARE
  zone text;
  finish timestamp;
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
  SELECT name INTO STRICT zone FROM pg_timezone_names WHERE extract(hour from now() AT TIME ZONE name)=0 LIMIT 1;
  finish:=now() AT TIME ZONE zone;
  t:=finish-interval '90 minutes';
  UPDATE public.lounges SET timezone=zone,allow_open_time_sessions=true,open_time_hourly_rate=100 WHERE id=l;
  UPDATE public.profiles SET role='super_admin' WHERE id=u;
  UPDATE public.shifts SET cashier_id=u WHERE lounge_id=l;
  UPDATE public.rooms SET open_time_enabled=true WHERE id=r;
  result:=public.start_open_time_session(r);
  SELECT * INTO STRICT b FROM public.bookings WHERE room_id=r;
  IF b.status<>'in_progress' OR b.payment_status<>'unpaid' THEN RAISE EXCEPTION 'bad walk-in'; END IF;
  PERFORM public.complete_booking_session(b.id);
END $test$;
ROLLBACK;
