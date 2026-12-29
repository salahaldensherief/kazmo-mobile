-- seed/run.cjs owns the transaction, the auth users and the temporary actors table.
DO $guard$
BEGIN
  IF current_setting('playspot.local_dev_marker', true) IS DISTINCT FROM '1'
     OR current_setting('loadtest.fixture') IN ('tgpdexoitemmpruepgyt','tmqhncduzlavgqoyjcmn')
     OR current_setting('loadtest.fixture') NOT IN ('kazmo-loadtest-20261229','kazmo-loadtest-20261229-b')
     OR EXISTS (
       SELECT FROM actors a LEFT JOIN auth.users u ON u.id = a.uid
       WHERE u.raw_app_meta_data->>'fixture' IS DISTINCT FROM current_setting('loadtest.fixture')
     )
  THEN RAISE EXCEPTION 'Foreign fixture or target'; END IF;
END $guard$;

CREATE FUNCTION pg_temp.k(n int) RETURNS uuid LANGUAGE sql AS $$
  SELECT ('00000000-0000-4000-8000-' || lpad(n::text,12,'0'))::uuid
$$;

INSERT INTO cities(id, name_en, name_ar) VALUES
  (pg_temp.k(501), 'Cairo', 'القاهرة'),
  (pg_temp.k(500), 'Alexandria', 'الإسكندرية')
ON CONFLICT DO NOTHING;

INSERT INTO lounges(
  id, owner_id, name, city, city_id, status, is_active, is_open, location_point,
  opening_time, closing_time, allow_cash_payment, require_prepaid_first_time,
  allow_future_bookings, allow_request_without_shift, timezone, instapay_account
)
SELECT pg_temp.k(i), uid, 'Arena '||i,
  CASE WHEN i%2=1 THEN 'Cairo' ELSE 'Alexandria' END,
  pg_temp.k(500+i%2), 'active', true, true,
  ST_SetSRID(ST_MakePoint(
    CASE WHEN i%2=1 THEN 31.24 ELSE 29.92 END+i*.002,
    CASE WHEN i%2=1 THEN 30.04 ELSE 31.2 END
  ),4326),
  '00:00','23:59',true,false,true,true,'Africa/Cairo','arena'||i||'@instapay'
FROM generate_series(1,12) i JOIN actors ON n=(i-1)%5
ON CONFLICT DO NOTHING;

INSERT INTO rooms(
  id, lounge_id, name, hourly_rate_single, hourly_rate_multi, is_active, is_available, device_type
)
SELECT pg_temp.k(100+i), pg_temp.k(1+i/6), 'Room '||i,80,120,true,true,'PS5'
FROM generate_series(0,71) i ON CONFLICT DO NOTHING;

INSERT INTO activity_types(id,name,label) VALUES
  (pg_temp.k(600),'console','Console'), (pg_temp.k(601),'football','Football')
ON CONFLICT DO NOTHING;

INSERT INTO room_activities(room_id,activity_type_id)
SELECT pg_temp.k(100+i),pg_temp.k(600+i%2) FROM generate_series(0,71) i
ON CONFLICT DO NOTHING;

INSERT INTO promotions(id,title,lounge_id,is_active)
SELECT pg_temp.k(700+i),'Weekend '||i,pg_temp.k(i),true FROM generate_series(1,2) i
ON CONFLICT DO NOTHING;

INSERT INTO lounge_staff(id,lounge_id,user_id,role)
SELECT pg_temp.k(800+n),pg_temp.k(n+1),uid,'cashier' FROM actors WHERE n<5
ON CONFLICT DO NOTHING;

UPDATE profiles SET full_name='Player '||n,is_setup_completed=true,is_active=true,
  role=CASE WHEN n<5 THEN 'cashier' ELSE 'user' END,
  lounge_id=CASE WHEN n<5 THEN pg_temp.k(n+1) END
FROM actors WHERE id=uid;

INSERT INTO shifts(id,lounge_id,staff_user_id,cashier_id)
SELECT pg_temp.k(900+i),pg_temp.k(i),uid,uid
FROM generate_series(1,12) i JOIN actors ON n=(i-1)%5
ON CONFLICT DO NOTHING;

INSERT INTO extras(id,lounge_id,name,price,category,stock_quantity,is_available,is_active)
SELECT pg_temp.k(1000+i),pg_temp.k(i),'Water',10,'drinks',5000,true,true
FROM generate_series(1,12) i ON CONFLICT DO NOTHING;

CREATE TEMP TABLE fixture_permissions AS
SELECT * FROM unnest(ARRAY[
  'bookings_create','bookings_view','shifts_view','requests_view','bookings.manage'
]) WITH ORDINALITY AS keys(p,ord);

INSERT INTO app_permissions(key,name_ar,name_en,category)
SELECT p,p,p,'bookings' FROM fixture_permissions ON CONFLICT DO NOTHING;
INSERT INTO staff_permissions(id,user_id,lounge_id,permission_key,is_enabled)
SELECT pg_temp.k(1200+n*10+ord::int),uid,pg_temp.k(n+1),p,true
FROM actors CROSS JOIN fixture_permissions WHERE n<5 ON CONFLICT DO NOTHING;

-- Use the corresponding staff identity for immediate session creation.
-- Player holds and checkouts in workload.js use real player JWTs.
DO $sessions$
DECLARE j int;
BEGIN
  FOR j IN 0..3 LOOP
    PERFORM set_config('request.jwt.claim.sub',(SELECT uid::text FROM actors WHERE n=j),true);
    INSERT INTO bookings(
      id,user_id,lounge_id,room_id,date,start_time,end_time,room_price,total_price,status,
      payment_method,play_mode,actual_start_time,shift_id,start_at,end_at,duration_minutes
    )
    SELECT pg_temp.k(1100+i),uid,pg_temp.k(1+i/6),pg_temp.k(100+i),
      t::date,t::time,(t+interval '1 hour')::time,80,80,'in_progress','cash','single',
      now(),pg_temp.k(901+i/6),t::time,(t+interval '1 hour')::time,60
    FROM generate_series(0,19) i JOIN actors ON n=5+i
    CROSS JOIN (SELECT date_trunc('hour',now() AT TIME ZONE 'Africa/Cairo') t) s
    WHERE i/6=j AND NOT EXISTS(SELECT FROM bookings WHERE id=pg_temp.k(1100+i));
  END LOOP;
END $sessions$;
