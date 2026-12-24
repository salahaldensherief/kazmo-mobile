import {createFixtureDatabase} from './runtime/database.mjs';
import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';

const db = await createFixtureDatabase();
const read = path => readFile(new URL(path, import.meta.url), 'utf8');

try {
  await db.exec(`
    CREATE ROLE anon;
    CREATE ROLE authenticated;
    CREATE ROLE service_role;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      timezone text DEFAULT 'Africa/Cairo'
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      user_id uuid,
      is_open_time boolean DEFAULT false,
      date date NOT NULL,
      start_time time without time zone,
      start_at time without time zone
    );
  `);

  await db.exec(
    await read('../migrations/20261224140000_minimum_booking_lead_time_60_minutes.sql'),
  );

  const loungeId = '22222222-2222-2222-2222-222222222221';
  const playerId = '11111111-1111-1111-1111-111111111111';

  await db.query(
    `INSERT INTO public.lounges (id, name, timezone) VALUES ($1, 'Cairo Lounge', 'Africa/Cairo')`,
    [loungeId],
  );

  // Constant exposes 60 minutes
  const minLead = (
    await db.query(`SELECT public.minimum_booking_lead_time_minutes() AS m`)
  ).rows[0].m;
  assert.equal(minLead, 60);

  // 1. Slot 59 minutes out is rejected with BOOKING_LEAD_TIME_TOO_SHORT
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, date, start_time)
       SELECT
         $1,
         $2,
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '59 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '59 minutes')::time`,
      [loungeId, playerId],
    ),
    err => {
      assert.match(err.message, /BOOKING_LEAD_TIME_TOO_SHORT/);
      return true;
    },
  );

  // 2. Slot 61 minutes out is accepted
  const accepted = await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, date, start_time)
     SELECT
       $1,
       $2,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '61 minutes')::date,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '61 minutes')::time
     RETURNING id`,
    [loungeId, playerId],
  );
  assert.equal(accepted.rows.length, 1);

  // 3. Past slot is still rejected with BOOKING_START_IN_PAST
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, date, start_time)
       SELECT
         $1,
         $2,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '5 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '5 minutes')::time`,
      [loungeId, playerId],
    ),
    err => {
      assert.match(err.message, /BOOKING_START_IN_PAST/);
      return true;
    },
  );

  // 4. Walk-in booking (user_id IS NULL) and open-time session can start immediately
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, date, start_time)
     SELECT
       $1,
       NULL,
       (now() AT TIME ZONE 'Africa/Cairo')::date,
       (now() AT TIME ZONE 'Africa/Cairo')::time`,
    [loungeId],
  );
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, is_open_time, date, start_time)
     SELECT
       $1,
       $2,
       true,
       (now() AT TIME ZONE 'Africa/Cairo')::date,
       (now() AT TIME ZONE 'Africa/Cairo')::time`,
    [loungeId, playerId],
  );

  console.log('PASS minimum_booking_lead_time_60_minutes.test.mjs');
} finally {
  await db.close();
}
