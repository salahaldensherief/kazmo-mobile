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
  CREATE TEMP TABLE cash_probe (LIKE public.bookings INCLUDING DEFAULTS);
  CREATE TRIGGER cash_guard BEFORE INSERT OR UPDATE ON cash_probe FOR EACH ROW EXECUTE FUNCTION public.enforce_cash_booking_approval();
  BEGIN
    INSERT INTO cash_probe(user_id,lounge_id,status,is_open_time,open_time_started_at,payment_method,date,start_time,end_time,room_price,total_price)
      VALUES(u,l,'in_progress',true,now(),'cash',current_date,'12:00','13:00',100,100);
    RAISE EXCEPTION 'player started session';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  INSERT INTO cash_probe(user_id,lounge_id,status,payment_method,date,start_time,end_time,room_price,total_price)
    VALUES(u,l,'upcoming','cash',current_date,'12:00','13:00',100,100);
  IF NOT EXISTS (SELECT FROM cash_probe WHERE status='pending') THEN RAISE EXCEPTION 'cash not pending'; END IF;
  BEGIN
    UPDATE cash_probe SET payment_status='paid';
    RAISE EXCEPTION 'player marked paid';
  EXCEPTION WHEN insufficient_privilege THEN NULL;
  END;
  UPDATE public.profiles SET role='super_admin' WHERE id=u;
  UPDATE cash_probe SET status='upcoming';
  INSERT INTO cash_probe(lounge_id,status,is_open_time,open_time_started_at,payment_method,date,start_time,end_time,room_price,total_price)
    VALUES(l,'in_progress',true,now(),'cash',current_date,'12:00','13:00',100,100);
END $test$;
ROLLBACK;
