BEGIN;
DO $test$
DECLARE
  c uuid := gen_random_uuid();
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
  result := public.create_my_booking_checkout(h,jsonb_build_array(jsonb_build_object('room_id',r)), '[]',null,'manual_transfer','01000000000',null,'TX12345678');
  SELECT * INTO STRICT b FROM public.bookings WHERE id=(result->>'primary_booking_id')::uuid;
  IF b.deposit_required IS DISTINCT FROM true OR b.deposit_amount IS DISTINCT FROM 10 OR b.credit_applied <> 90 THEN
    RAISE EXCEPTION 'wrong deposit: % %',b.deposit_required,b.deposit_amount;
  END IF;
  INSERT INTO auth.users(id,email) VALUES(c,c::text||'@example.invalid');
  UPDATE public.profiles SET role='super_admin',is_active=true,is_banned=false WHERE id=c;
  PERFORM set_config('request.jwt.claim.sub',c::text,true);
  UPDATE public.shifts SET cashier_id=c WHERE lounge_id=l;
  UPDATE public.bookings SET confirmation_status='confirmed',receipt_url='fixture' WHERE id=b.id;
  PERFORM public.verify_booking_deposit_transfer(b.id,(SELECT id FROM public.shifts WHERE lounge_id=l),gen_random_uuid(),'fixture','lounge');
  PERFORM set_config('request.jwt.claim.sub',u::text,true);
  result := public.cancel_my_booking(b.id);
  IF (SELECT sum(delta_amount) FROM public.lounge_credit_ledger WHERE user_id=u) IS DISTINCT FROM 90::numeric
     OR NOT EXISTS (SELECT FROM public.customer_refund_requests WHERE booking_id=b.id AND amount=10) THEN
    RAISE EXCEPTION 'credit not restored separately';
  END IF;
  BEGIN
    PERFORM public.cancel_my_booking(b.id);
    RAISE EXCEPTION 'duplicate accepted';
  EXCEPTION WHEN SQLSTATE '55000' THEN NULL;
  END;
END $test$;
ROLLBACK;
