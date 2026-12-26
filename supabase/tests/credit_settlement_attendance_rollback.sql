-- Run only in a disposable, synthetic PlaySpot lab with the local webhook stub.
BEGIN;
DO $test$
DECLARE
  lounge uuid := gen_random_uuid();
  city_id_qa uuid := gen_random_uuid();
  player uuid := gen_random_uuid();
  actor uuid := gen_random_uuid();
  room uuid := gen_random_uuid();
  shift_qa uuid := gen_random_uuid();
  reservation uuid := gen_random_uuid();
  sale uuid := gen_random_uuid();
  op uuid := gen_random_uuid();
  event_id uuid;
  receipt jsonb;
  result jsonb;
  i integer;
BEGIN
  IF NOT EXISTS (SELECT FROM private.local_development_environment WHERE environment='synthetic-only-v1') THEN
    RAISE EXCEPTION 'Isolated fixture required';
  END IF;
  INSERT INTO public.cities(id,name_ar,name_en,is_active) VALUES(city_id_qa,'QA','QA',false);
  INSERT INTO public.lounges(id,name,city_id,status,is_active,allow_cash_payment,require_prepaid_first_time,vodafone_cash_number)
    VALUES(lounge,'QA settlement',city_id_qa,'active',true,true,false,'00000000000');
  INSERT INTO auth.users(id,email,raw_user_meta_data)
    SELECT id,id||'@example.invalid','{"full_name":"QA"}'::jsonb FROM unnest(array[player,actor]) id;
  INSERT INTO public.rooms(id,lounge_id,name,hourly_rate_single,hourly_rate_multi)
    VALUES(room,lounge,'QA',100,150);
  UPDATE public.profiles SET role='staff',lounge_id=lounge WHERE id=actor;
  INSERT INTO public.shifts(id,lounge_id,cashier_id,status,opened_at) VALUES(shift_qa,lounge,actor,'open',now());
  INSERT INTO public.bookings(id,lounge_id,room_id,user_id,date,start_time,end_time,room_price,total_price,
      status,payment_status,payment_method,confirmation_status,receipt_url,sender_wallet_phone,
      transaction_reference,deposit_required,deposit_amount)
    VALUES(reservation,lounge,room,player,current_date+2,'14:00','15:00',100,100,
      'pending','unpaid','manual_transfer','confirmed','https://example.invalid/qa','01000000000',
      'QA-'||reservation,true,20);
  PERFORM set_config('request.jwt.claim.sub',actor::text,true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.create_tournament(lounge,city_id_qa,'QA','QA','QA',8,8,0,
      now()+interval '1 hour',now()+interval '2 hours',15,now()+interval '3 hours',
      now()+interval '4 hours',now()+interval '5 hours');
    RAISE EXCEPTION 'staff created tournament';
  EXCEPTION WHEN raise_exception THEN
    IF SQLERRM <> 'not_authorized' THEN RAISE; END IF;
  END;
  RESET ROLE;
  UPDATE public.profiles SET role='manager' WHERE id=actor;
  SET LOCAL ROLE authenticated;
  SELECT id INTO event_id FROM public.create_tournament(lounge,city_id_qa,'QA','QA','QA',8,8,0,
    now()+interval '1 hour',now()+interval '2 hours',15,now()+interval '3 hours',
    now()+interval '4 hours',now()+interval '5 hours');
  RESET ROLE;
  INSERT INTO public.tournament_participants(tournament_id,user_id,payment_status)
    VALUES(event_id,player,'unpaid');
  SET LOCAL ROLE authenticated;
  PERFORM public.cancel_tournament(event_id,'QA');
  RESET ROLE;
  IF NOT EXISTS (SELECT FROM public.tournament_participants WHERE tournament_id=event_id
      AND registration_status='cancelled' AND payment_status='unpaid') THEN RAISE EXCEPTION 'cancel failed'; END IF;
  UPDATE public.profiles SET role='cashier' WHERE id=actor;
  INSERT INTO public.staff_permissions(lounge_id,user_id,permission_key,is_enabled)
    VALUES(lounge,actor,'billing_checkout',true),(lounge,actor,'sessions_control',true),(lounge,actor,'bookings.view',true);
  SET LOCAL ROLE authenticated;
  PERFORM public.verify_booking_deposit_transfer(reservation,shift_qa,gen_random_uuid(),'QA','lounge');
  BEGIN
    PERFORM public.record_booking_no_show(reservation,'early');
    RAISE EXCEPTION 'future no-show accepted';
  EXCEPTION WHEN SQLSTATE '55000' THEN
    IF SQLERRM <> 'NO_SHOW_GRACE_NOT_ELAPSED' THEN RAISE; END IF;
  END;
  RESET ROLE;
  IF NOT EXISTS (SELECT FROM public.bookings WHERE id=reservation AND status='upcoming'
     AND payment_status='partial' AND deposit_paid AND NOT deposit_forfeited) THEN
    RAISE EXCEPTION 'deposit state mismatch';
  END IF;
  -- Roll back attendance so the same verified fixture can exercise cancellation.
  BEGIN
    SET LOCAL ROLE authenticated;
    PERFORM public.start_booking_session(reservation);
    RESET ROLE;
    IF NOT EXISTS (SELECT FROM public.bookings WHERE id=reservation AND status='in_progress') THEN
      RAISE EXCEPTION 'verified deposit did not start';
    END IF;
    RAISE SQLSTATE 'ZQ001';
  EXCEPTION WHEN SQLSTATE 'ZQ001' THEN NULL; END;
  PERFORM set_config('request.jwt.claim.sub',player::text,true);
  SET LOCAL ROLE authenticated;
  PERFORM public.cancel_my_booking(reservation,'QA','lounge_credit');
  RESET ROLE;
  PERFORM set_config('request.jwt.claim.sub','',true);
  FOR i IN 3..5 LOOP
    INSERT INTO public.bookings(lounge_id,room_id,user_id,date,start_time,end_time,room_price,total_price,
       status,payment_status,payment_method,confirmation_status,sender_wallet_phone,transaction_reference)
      VALUES(lounge,room,player,current_date+i,'14:00','15:00',100,100,'completed','unpaid',
        'manual_transfer','confirmed','01000000000',gen_random_uuid()::text);
  END LOOP;
  INSERT INTO public.bookings(id,lounge_id,room_id,user_id,date,start_time,end_time,room_price,total_price,
      status,payment_status,payment_method)
    VALUES(sale,lounge,room,player,current_date+7,'14:00','15:00',100,100,'completed','unpaid','cash');
  PERFORM public.apply_player_lounge_credit_to_booking(player,lounge,sale,100);
  IF (SELECT credit_applied FROM public.bookings WHERE id=sale) IS DISTINCT FROM 20 THEN
    RAISE EXCEPTION 'credit not applied';
  END IF;
  PERFORM set_config('request.jwt.claim.sub',actor::text,true);
  SET LOCAL ROLE authenticated;
  BEGIN
    PERFORM public.checkout_booking_cash_credit_v1(sale,shift_qa,10000,gen_random_uuid());
    RAISE EXCEPTION 'gross overcollection accepted';
  EXCEPTION WHEN SQLSTATE '22023' THEN NULL; END;
  receipt:=public.checkout_booking_cash_credit_v1(sale,shift_qa,3000,op);
  IF (receipt->>'due_minor')::numeric IS DISTINCT FROM 5000 THEN RAISE EXCEPTION 'partial %',receipt; END IF;
  receipt:=public.checkout_booking_cash_credit_v1(sale,shift_qa,3000,op);
  IF (receipt->>'replayed')::boolean IS NOT TRUE THEN RAISE EXCEPTION 'missing replay'; END IF;
  result:=public.get_lounge_bookings_page(lounge,1,50);
  IF position(sale::text in result::text)=0 OR position('credit_applied' in result::text)=0 THEN
    RAISE EXCEPTION 'page omitted credit';
  END IF;
  PERFORM public.get_all_bookings_admin(lounge,NULL,50,0);
  RESET ROLE;
  IF (private.booking_financial_amounts(sale)->>'balance_due_minor')::numeric IS DISTINCT FROM 5000 THEN
    RAISE EXCEPTION 'read contract did not account for credit';
  END IF;
  SET LOCAL ROLE authenticated;
  receipt:=public.checkout_booking_cash_atomic(sale,shift_qa,NULL,gen_random_uuid());
  RESET ROLE;
  IF (receipt->>'collected_minor')::numeric IS DISTINCT FROM 5000
      OR (receipt->>'due_minor')::numeric IS DISTINCT FROM 0
      OR (SELECT sum(amount) FROM public.shift_payments WHERE booking_id=sale) IS DISTINCT FROM 80
      OR (SELECT sum(amount_minor) FROM private.booking_money_movements WHERE booking_id=sale) IS DISTINCT FROM 8000
      OR NOT EXISTS (SELECT FROM public.bookings WHERE id=sale AND payment_status='paid' AND total_price=100)
      OR NOT EXISTS (SELECT FROM public.payments WHERE booking_id=sale AND amount=80) THEN
    RAISE EXCEPTION 'settlement mismatch %',receipt;
  END IF;
END $test$;
ROLLBACK;
