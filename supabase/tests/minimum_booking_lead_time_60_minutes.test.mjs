import {createFixtureDatabase} from './runtime/database.mjs';
import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';

const db = await createFixtureDatabase();
const read = path => readFile(new URL(path, import.meta.url), 'utf8');

try {
  await db.exec(`
    CREATE SCHEMA IF NOT EXISTS auth;
    CREATE ROLE anon;
    CREATE ROLE authenticated;
    CREATE ROLE service_role;

    CREATE TYPE public.booking_status AS ENUM (
      'pending', 'upcoming', 'in_progress', 'completed', 'cancelled', 'rejected', 'expired'
    );

    CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
    $$;

    CREATE OR REPLACE FUNCTION public.is_super_admin() RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT false
    $$;

    CREATE OR REPLACE FUNCTION public.has_lounge_permission(p_lounge_id uuid, p_permission text)
    RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT COALESCE(current_setting('test.staff', true), '') = 'on'
    $$;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      timezone text DEFAULT 'Africa/Cairo',
      is_active boolean DEFAULT true,
      opening_time time without time zone,
      closing_time time without time zone,
      allow_future_bookings boolean DEFAULT true,
      allow_request_without_shift boolean DEFAULT true,
      future_booking_max_days_advance integer DEFAULT 14
    );

    CREATE TABLE public.rooms (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      is_active boolean DEFAULT true,
      is_available boolean DEFAULT true,
      status text DEFAULT 'available'
    );

    CREATE TABLE public.shifts (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      status text NOT NULL,
      closed_at timestamptz
    );

    CREATE TABLE public.booking_holds (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      hold_token uuid NOT NULL,
      user_id uuid NOT NULL,
      lounge_id uuid NOT NULL,
      room_id uuid NOT NULL,
      start_at timestamp without time zone NOT NULL,
      end_at timestamp without time zone NOT NULL,
      expires_at timestamptz NOT NULL,
      released_at timestamptz
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      room_id uuid,
      user_id uuid,
      is_open_time boolean DEFAULT false,
      date date NOT NULL,
      start_time time without time zone,
      start_at time without time zone,
      status public.booking_status NOT NULL DEFAULT 'pending',
      cashier_capacity_period tsrange
    );
  `);

  await db.exec(
    await read('../migrations/20261224140000_minimum_booking_lead_time_60_minutes.sql'),
  );

  const loungeId = '22222222-2222-2222-2222-222222222221';
  const roomId = '55555555-5555-5555-5555-555555555551';
  const playerId = '11111111-1111-1111-1111-111111111111';

  await db.query(
    `INSERT INTO public.lounges (id, name, timezone) VALUES ($1, 'Cairo Lounge', 'Africa/Cairo')`,
    [loungeId],
  );
  await db.query(
    `INSERT INTO public.rooms (id, lounge_id) VALUES ($1, $2)`,
    [roomId, loungeId],
  );
  await db.query(
    `INSERT INTO public.shifts (lounge_id, status, closed_at) VALUES ($1, 'open', NULL)`,
    [loungeId],
  );

  // Constant exposes 60 minutes
  const minLead = (
    await db.query(`SELECT public.minimum_booking_lead_time_minutes() AS m`)
  ).rows[0].m;
  assert.equal(minLead, 60);

  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [playerId]);

  // 1. acquire_booking_hold refuses a slot 59 minutes out with a typed code
  const hold59 = (
    await db.query(
      `SELECT public.acquire_booking_hold(
         ARRAY[$1]::uuid[],
         (now() AT TIME ZONE 'Africa/Cairo') + interval '59 minutes',
         (now() AT TIME ZONE 'Africa/Cairo') + interval '119 minutes'
       ) AS res`,
      [roomId],
    )
  ).rows[0].res;
  assert.equal(hold59.success, false);
  assert.equal(hold59.error_code, 'BOOKING_LEAD_TIME_TOO_SHORT');
  assert.equal(hold59.minimum_lead_time_minutes, 60);

  // 2. acquire_booking_hold accepts a slot 61 minutes out
  const hold61 = (
    await db.query(
      `SELECT public.acquire_booking_hold(
         ARRAY[$1]::uuid[],
         (now() AT TIME ZONE 'Africa/Cairo') + interval '61 minutes',
         (now() AT TIME ZONE 'Africa/Cairo') + interval '121 minutes'
       ) AS res`,
      [roomId],
    )
  ).rows[0].res;
  assert.equal(hold61.success, true);

  // 3. Past slot is still refused as BOOKING_START_IN_PAST (single shape)
  const holdPast = (
    await db.query(
      `SELECT public.acquire_booking_hold(
         ARRAY[$1]::uuid[],
         (now() AT TIME ZONE 'Africa/Cairo') - interval '5 minutes',
         (now() AT TIME ZONE 'Africa/Cairo') + interval '55 minutes'
       ) AS res`,
      [roomId],
    )
  ).rows[0].res;
  assert.equal(holdPast.success, false);
  assert.equal(holdPast.error_code, 'BOOKING_START_IN_PAST');

  // 4. Direct INSERT 59 minutes out is rejected with BOOKING_LEAD_TIME_TOO_SHORT
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [playerId]);
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
       SELECT $1, $2, $3,
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '59 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '59 minutes')::time`,
      [loungeId, roomId, playerId],
    ),
    err => {
      assert.match(err.message, /BOOKING_LEAD_TIME_TOO_SHORT/);
      return true;
    },
  );

  // 5. Direct INSERT 61 minutes out is accepted
  const accepted = await db.query(
    `INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
     SELECT $1, $2, $3,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '61 minutes')::date,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '61 minutes')::time
     RETURNING id`,
    [loungeId, roomId, playerId],
  );
  assert.equal(accepted.rows.length, 1);

  // 6. Past direct INSERT is still rejected with BOOKING_START_IN_PAST
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
       SELECT $1, $2, $3,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '5 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '5 minutes')::time`,
      [loungeId, roomId, playerId],
    ),
    err => {
      assert.match(err.message, /BOOKING_START_IN_PAST/);
      return true;
    },
  );

  // 7. Walk-in booking (user_id IS NULL) and open-time session can start immediately
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, date, start_time)
     SELECT $1, NULL, (now() AT TIME ZONE 'Africa/Cairo')::date,
       (now() AT TIME ZONE 'Africa/Cairo')::time`,
    [loungeId],
  );
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, is_open_time, date, start_time)
     SELECT $1, $2, true, (now() AT TIME ZONE 'Africa/Cairo')::date,
       (now() AT TIME ZONE 'Africa/Cairo')::time`,
    [loungeId, playerId],
  );

  // 8. A hold-backed INSERT is NOT re-checked: a slot held 61 minutes out and
  //    paid after time passed (now 55 minutes out) is still accepted.
  await db.exec(`
    DO $$
    DECLARE v_start timestamp without time zone;
    BEGIN
      v_start := (now() AT TIME ZONE 'Africa/Cairo') + interval '55 minutes';
      INSERT INTO public.booking_holds (hold_token, user_id, lounge_id, room_id, start_at, end_at, expires_at)
      VALUES (gen_random_uuid(), '${playerId}', '${loungeId}', '${roomId}',
        v_start, v_start + interval '60 minutes', now() + interval '10 minutes');
      INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
      VALUES ('${loungeId}', '${roomId}', '${playerId}', v_start::date, v_start::time);
    END $$;
  `);

  // 9. UPDATE moving the start time earlier is checked
  const moved = await db.query(
    `INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
     SELECT $1, $2, $3,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '180 minutes')::date,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '180 minutes')::time
     RETURNING id`,
    [loungeId, roomId, playerId],
  );
  const movedId = moved.rows[0].id;
  await assert.rejects(
    db.query(
      `UPDATE public.bookings
       SET date = ((now() AT TIME ZONE 'Africa/Cairo') + interval '30 minutes')::date,
           start_time = ((now() AT TIME ZONE 'Africa/Cairo') + interval '30 minutes')::time
       WHERE id = $1`,
      [movedId],
    ),
    err => {
      assert.match(err.message, /BOOKING_LEAD_TIME_TOO_SHORT/);
      return true;
    },
  );

  // 10. Staff-created booking for a registered customer is exempt
  await db.query(`SELECT set_config('test.staff', 'on', false)`);
  await db.query(
    `INSERT INTO public.bookings (lounge_id, room_id, user_id, date, start_time)
     SELECT $1, $2, $3,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '30 minutes')::date,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '30 minutes')::time`,
    [loungeId, roomId, playerId],
  );
  await db.query(`SELECT set_config('test.staff', 'off', false)`);

  console.log('PASS minimum_booking_lead_time_60_minutes.test.mjs');
} finally {
  await db.close();
}
