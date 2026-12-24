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
      'pending',
      'upcoming',
      'in_progress',
      'completed',
      'cancelled',
      'rejected',
      'expired'
    );

    CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
    $$;

    CREATE OR REPLACE FUNCTION public.is_super_admin() RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT true
    $$;

    CREATE OR REPLACE FUNCTION public.has_lounge_permission(p_lounge_id uuid, p_permission text)
    RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT true
    $$;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      timezone text DEFAULT 'Africa/Cairo'
    );

    CREATE TABLE public.rooms (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      status text DEFAULT 'available',
      is_available boolean DEFAULT true,
      is_active boolean DEFAULT true,
      updated_at timestamptz DEFAULT now(),
      CONSTRAINT rooms_status_check CHECK (status IN ('available', 'maintenance', 'occupied', 'deleted'))
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      room_id uuid REFERENCES public.rooms(id),
      user_id uuid,
      status public.booking_status NOT NULL DEFAULT 'upcoming',
      date date NOT NULL,
      start_time time without time zone,
      start_at time without time zone,
      checked_in_at timestamptz,
      actual_start_time timestamptz,
      payment_method text NOT NULL DEFAULT 'manual_transfer',
      payment_status text NOT NULL DEFAULT 'unpaid',
      deposit_paid boolean NOT NULL DEFAULT false,
      deposit_amount numeric NOT NULL DEFAULT 0,
      cancellation_reason text,
      updated_at timestamptz DEFAULT now()
    );
  `);

  await db.exec(
    await read('../migrations/20261224160000_unified_no_show_lifecycle.sql'),
  );

  const loungeId = '22222222-2222-2222-2222-222222222221';
  const room1 = '33333333-3333-3333-3333-333333333331';
  const room2 = '33333333-3333-3333-3333-333333333332';
  const room3 = '33333333-3333-3333-3333-333333333333';
  const staffId = '99999999-9999-9999-9999-999999999999';

  await db.query(
    `INSERT INTO public.lounges (id, name, timezone) VALUES ($1, 'Grace Lounge', 'Africa/Cairo')`,
    [loungeId],
  );
  await db.query(
    `INSERT INTO public.rooms (id, lounge_id, status, is_available)
     VALUES ($1, $4, 'occupied', false), ($2, $4, 'occupied', false), ($3, $4, 'occupied', false)`,
    [room1, room2, room3, loungeId],
  );

  // Default grace period is 15 minutes
  const grace = (
    await db.query(`SELECT no_show_grace_minutes FROM public.lounges WHERE id = $1`, [loungeId])
  ).rows[0].no_show_grace_minutes;
  assert.equal(grace, 15);

  // 1. Prepaid booking 20m past start, not checked in -> becomes no_show with deposit forfeited + room released
  const prepaidId = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, status, date, start_time, payment_method, payment_status, deposit_paid, deposit_amount)
       SELECT $1, $2, 'upcoming',
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::time,
         'manual_transfer', 'partial', true, 40
       RETURNING id`,
      [loungeId, room1],
    )
  ).rows[0].id;

  // 2. Cash booking 20m past start, not checked in -> becomes no_show after same grace period
  const cashId = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, status, date, start_time, payment_method, payment_status, deposit_paid)
       SELECT $1, $2, 'upcoming',
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::time,
         'cash', 'unpaid', false
       RETURNING id`,
      [loungeId, room2],
    )
  ).rows[0].id;

  // 3. Checked-in booking 20m past start -> MUST NOT become no_show
  const checkedInId = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, status, date, start_time, checked_in_at, payment_method)
       SELECT $1, $2, 'upcoming',
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') - interval '20 minutes')::time,
         now() - interval '18 minutes', 'cash'
       RETURNING id`,
      [loungeId, room3],
    )
  ).rows[0].id;

  const processedCount = (
    await db.query(`SELECT public.process_no_show_bookings() AS n`)
  ).rows[0].n;
  assert.equal(processedCount, 2);

  const prepaidRow = (
    await db.query(
      `SELECT status::text, no_show_reason, deposit_forfeited, deposit_forfeited_reason FROM public.bookings WHERE id = $1`,
      [prepaidId],
    )
  ).rows[0];
  assert.equal(prepaidRow.status, 'no_show');
  assert.equal(prepaidRow.no_show_reason, 'AUTO_NO_SHOW_GRACE_EXPIRED');
  assert.equal(prepaidRow.deposit_forfeited, true);
  assert.equal(prepaidRow.deposit_forfeited_reason, 'NO_SHOW_DEPOSIT_KEPT_BY_LOUNGE');

  const cashRow = (
    await db.query(
      `SELECT status::text, no_show_reason, deposit_forfeited FROM public.bookings WHERE id = $1`,
      [cashId],
    )
  ).rows[0];
  assert.equal(cashRow.status, 'no_show');
  assert.equal(cashRow.deposit_forfeited, false);

  const checkedInRow = (
    await db.query(`SELECT status::text FROM public.bookings WHERE id = $1`, [checkedInId])
  ).rows[0];
  assert.equal(checkedInRow.status, 'upcoming');

  // Room 1 and Room 2 are released (available) and Room 3 (checked in) stays occupied
  const releasedRooms = (
    await db.query(`SELECT status, is_available FROM public.rooms WHERE id IN ($1, $2)`, [room1, room2])
  ).rows;
  for (const r of releasedRooms) {
    assert.equal(r.status, 'available');
    assert.equal(r.is_available, true);
  }
  const stillOccupied = (
    await db.query(`SELECT status FROM public.rooms WHERE id = $1`, [room3])
  ).rows[0];
  assert.equal(stillOccupied.status, 'occupied');

  // The released rooms satisfy the real bookable predicate used by acquire_booking_hold
  // (is_active AND is_available AND status not maintenance/deleted).
  const bookableCount = (
    await db.query(
      `SELECT count(*)::int AS n FROM public.rooms
       WHERE id IN ($1, $2) AND is_active IS TRUE
         AND (is_available IS TRUE OR status = 'occupied')
         AND COALESCE(status, '') NOT IN ('maintenance', 'deleted')`,
      [room1, room2],
    )
  ).rows[0].n;
  assert.equal(bookableCount, 2);

  // 4. Manual staff record_booking_no_show records no_show + reason + deposit kept
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [staffId]);
  await db.query(
    `UPDATE public.rooms SET status = 'occupied', is_available = false WHERE id = $1`,
    [room1],
  );
  const manualId = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, status, date, start_time, payment_method, payment_status, deposit_paid, deposit_amount)
       SELECT $1, $2, 'upcoming',
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '5 minutes')::date,
         ((now() AT TIME ZONE 'Africa/Cairo') + interval '5 minutes')::time,
         'manual_transfer', 'partial', true, 50
       RETURNING id`,
      [loungeId, room1],
    )
  ).rows[0].id;

  const manualRes = (
    await db.query(`SELECT public.record_booking_no_show($1, 'لم يحضر العميل في الموعد') AS res`, [manualId])
  ).rows[0].res;
  assert.equal(manualRes.status, 'no_show');
  assert.equal(manualRes.deposit_forfeited, true);

  const room1AfterManual = (
    await db.query(`SELECT status, is_available FROM public.rooms WHERE id = $1`, [room1])
  ).rows[0];
  assert.equal(room1AfterManual.status, 'available');
  assert.equal(room1AfterManual.is_available, true);

  // A fresh booking on the released room succeeds: the room is actually bookable again.
  const rebooked = await db.query(
    `INSERT INTO public.bookings (lounge_id, room_id, status, date, start_time, payment_method)
     SELECT $1, $2, 'upcoming',
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '2 hours')::date,
       ((now() AT TIME ZONE 'Africa/Cairo') + interval '2 hours')::time,
       'manual_transfer'
     RETURNING id`,
    [loungeId, room1],
  );
  assert.equal(rebooked.rows.length, 1);

  console.log('PASS unified_no_show_lifecycle.test.mjs');
} finally {
  await db.close();
}
