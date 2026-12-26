BEGIN;
DO $test$
DECLARE
  u uuid := gen_random_uuid();
  l uuid := gen_random_uuid();
  city public.cities.id%type;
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
  UPDATE public.profiles SET role='super_admin' WHERE id=u;
  INSERT INTO auth.users(id,email) VALUES(r,r::text||'@example.invalid');
  INSERT INTO public.cities(name_ar,name_en) VALUES('Test','Test') RETURNING id INTO city;
  INSERT INTO public.tournaments(id,lounge_id,city_id,title_ar,game_name,bracket_size,max_participants,registration_opens_at,registration_closes_at,check_in_opens_at,check_in_closes_at,tournament_starts_at,created_by,entry_fee)
    VALUES(h,l,city,'Test','Game',8,8,now(),t,t+interval '1 hour',t+interval '2 hours',t+interval '3 hours',u,50);
  INSERT INTO public.tournament_participants(tournament_id,user_id,payment_status) VALUES(h,u,'paid'),(h,r,'unpaid');
  PERFORM public.cancel_tournament(h,'fixture');
  IF (SELECT count(*) FROM public.tournament_refunds WHERE tournament_id=h)<>1
    OR NOT EXISTS (SELECT FROM public.tournament_participants WHERE tournament_id=h AND user_id=u AND payment_status='refund_pending')
    OR NOT EXISTS (SELECT FROM public.tournament_participants WHERE tournament_id=h AND user_id=r AND payment_status='unpaid' AND registration_status='cancelled')
  THEN RAISE EXCEPTION 'tournament refund mismatch'; END IF;
END $test$;
ROLLBACK;
