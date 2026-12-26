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
  INSERT INTO public.booking_holds(hold_token,user_id,lounge_id,room_id,start_at,end_at,expires_at)
    VALUES(h,u,l,r,t,t+interval '1 hour',now()+interval '10 minutes');
  result := public.create_my_booking_checkout(h,jsonb_build_array(jsonb_build_object('room_id',r)), '[]',null,'manual_transfer','01000000000',null,'TX12345678');
  SELECT * INTO STRICT b FROM public.bookings WHERE id=(result->>'primary_booking_id')::uuid;
  IF b.deposit_required IS DISTINCT FROM true OR b.deposit_amount IS DISTINCT FROM 20 THEN
    RAISE EXCEPTION 'wrong deposit: % %',b.deposit_required,b.deposit_amount;
  END IF;
  UPDATE public.profiles SET role='super_admin' WHERE id=u;
  PERFORM public.record_booking_no_show(b.id,'fixture');
  IF EXISTS (SELECT FROM public.get_room_bookings_for_date(l,t::date) WHERE room_id=r) THEN
    RAISE EXCEPTION 'no show blocks room read';
  END IF;
  PERFORM public.acquire_booking_hold(ARRAY[r],t,t+interval '1 hour');
END $test$;
ROLLBACK;
