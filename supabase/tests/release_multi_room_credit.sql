BEGIN;
DO $test$
DECLARE
  second_room uuid:=gen_random_uuid();
  requests jsonb;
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
  INSERT INTO public.bookings(room_id,lounge_id,user_id,date,start_time,end_time,room_price,total_price,status,payment_method,sender_wallet_phone)
    VALUES(r,l,u,current_date+2,'12:00','13:00',100,100,'cancelled','manual_transfer','01000000000') RETURNING * INTO b;
  WITH req AS (
    INSERT INTO public.customer_refund_requests(booking_id,user_id,lounge_id,amount,refund_method,reason,status)
    VALUES(b.id,u,l,90,'lounge_credit','fixture','settled_by_credit') RETURNING id
  )
  INSERT INTO public.lounge_credit_ledger(user_id,lounge_id,booking_id,refund_request_id,movement_type,delta_amount,balance_after,created_at)
    SELECT u,l,b.id,id,'credit_from_cancellation',90,90,now()-interval '1 day' FROM req;
  INSERT INTO public.rooms(id,name,lounge_id,hourly_rate_single,status,is_available,is_active)
    VALUES(second_room,'Fixture 2',l,100,'available',true,true);
  INSERT INTO public.booking_holds(hold_token,user_id,lounge_id,room_id,start_at,end_at,expires_at)
    VALUES(h,u,l,second_room,t,t+interval '1 hour',now()+interval '10 minutes');
  requests:=jsonb_build_array(jsonb_build_object('room_id',r),jsonb_build_object('room_id',second_room));
  result:=public.quote_my_booking_checkout(h,requests);
  IF (result#>>'{reservation_deposit,amount}')::numeric IS DISTINCT FROM 30 THEN
    RAISE EXCEPTION 'wrong multi-room quote %', result->'reservation_deposit';
  END IF;
  result:=public.create_my_booking_checkout(h,requests,'[]',null,'manual_transfer','01000000000',null,'TX12345678');
  IF (result#>>'{quote,reservation_deposit,amount}')::numeric IS DISTINCT FROM 30 OR
     (result#>>'{quote,payable_after_credit}')::numeric IS DISTINCT FROM 110 THEN
    RAISE EXCEPTION 'confirmed quote diverged';
  END IF;
  IF (SELECT sum(deposit_amount) FROM public.bookings WHERE user_id=u AND status='pending') IS DISTINCT FROM 30::numeric
     OR (SELECT sum(credit_applied) FROM public.bookings WHERE user_id=u) <> 90
     OR public.get_player_lounge_credit_balance(u,l) <> 0 THEN
    RAISE EXCEPTION 'multi-room allocation mismatch';
  END IF;
END $test$;
ROLLBACK;
