import {createFixtureDatabase} from './runtime/database.mjs';
import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';

const db = await createFixtureDatabase();
const read = path => readFile(new URL(path, import.meta.url), 'utf8');

try {
  await db.exec(`
    CREATE SCHEMA IF NOT EXISTS auth;
    CREATE SCHEMA IF NOT EXISTS private;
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

    CREATE OR REPLACE FUNCTION private.require_active_booking_actor()
    RETURNS void LANGUAGE plpgsql AS $$
    BEGIN
      RETURN;
    END;
    $$;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      allow_cash_payment boolean DEFAULT true,
      require_prepaid_first_time boolean DEFAULT true,
      vodafone_cash_number text DEFAULT '01012345678',
      wallet_number text,
      instapay_account text,
      instapay_handle text
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      user_id uuid,
      status public.booking_status NOT NULL DEFAULT 'pending',
      date date NOT NULL,
      start_time time without time zone,
      start_at time without time zone,
      payment_method text NOT NULL,
      sender_wallet_phone text,
      is_first_booking boolean DEFAULT false
    );

    CREATE OR REPLACE FUNCTION private.build_my_booking_checkout_quote(
      p_user_id uuid,
      p_hold_token uuid,
      p_room_requests jsonb,
      p_extra_items jsonb DEFAULT '[]'::jsonb,
      p_voucher_code text DEFAULT NULL::text
    )
    RETURNS jsonb LANGUAGE plpgsql AS $$
    BEGIN
      RETURN jsonb_build_object(
        'success', true,
        'hold_token', p_hold_token,
        'lounge_id', p_room_requests->0->>'lounge_id',
        'final_total', 100
      );
    END;
    $$;
  `);

  await db.exec(
    await read('../migrations/20261224130000_cash_unlock_three_completed_per_lounge.sql'),
  );

  await db.exec(`
    CREATE TRIGGER trg_bookings_validate_payment_policy
      BEFORE INSERT OR UPDATE OF lounge_id, payment_method, sender_wallet_phone, is_first_booking
      ON public.bookings
      FOR EACH ROW
      EXECUTE FUNCTION public.validate_booking_payment_policy();
  `);

  const playerId = '11111111-1111-1111-1111-111111111111';
  const loungeA = '22222222-2222-2222-2222-222222222221';
  const loungeB = '22222222-2222-2222-2222-222222222222';
  const cashOffLounge = '22222222-2222-2222-2222-222222222223';
  const holdToken = '33333333-3333-3333-3333-333333333333';

  await db.query(
    `INSERT INTO public.lounges (id, name, allow_cash_payment, require_prepaid_first_time)
     VALUES
       ($1, 'Lounge A', true, true),
       ($2, 'Lounge B', true, false),
       ($3, 'Cash Off Lounge', false, false)`,
    [loungeA, loungeB, cashOffLounge],
  );

  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [playerId]);

  const quoteFor = async loungeId =>
    (
      await db.query(
        `SELECT public.quote_my_booking_checkout($1, $2::jsonb) AS q`,
        [holdToken, JSON.stringify([{lounge_id: loungeId}])],
      )
    ).rows[0].q;

  // 1. Cancelled / expired / rejected / pending / upcoming / in_progress do not count
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method, sender_wallet_phone)
     VALUES
       ($1, $2, 'cancelled',   '2026-12-01', '12:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'expired',     '2026-12-02', '12:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'rejected',    '2026-12-03', '12:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'pending',     '2026-12-04', '12:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'upcoming',    '2026-12-05', '12:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'in_progress', '2026-12-06', '12:00', 'manual_transfer', '01099998888')`,
    [loungeA, playerId],
  );

  let q = await quoteFor(loungeA);
  assert.equal(q.completed_bookings_at_lounge, 0);
  assert.equal(q.remaining_bookings_for_cash, 3);
  assert.equal(q.cash_available, false);

  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method)
       VALUES ($1, $2, 'pending', '2026-12-10', '14:00', 'cash')`,
      [loungeA, playerId],
    ),
    err => /CASH_REQUIRES_COMPLETED_BOOKINGS:3/.test(err.message),
  );

  // 2. Duplicate start time does not count twice (2 rows at same slot = 1)
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method, sender_wallet_phone)
     VALUES
       ($1, $2, 'completed', '2026-12-07', '14:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'completed', '2026-12-07', '14:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'completed', '2026-12-08', '16:00', 'manual_transfer', '01099998888')`,
    [loungeA, playerId],
  );

  q = await quoteFor(loungeA);
  assert.equal(q.completed_bookings_at_lounge, 2);
  assert.equal(q.remaining_bookings_for_cash, 1);
  assert.equal(q.cash_available, false);

  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method)
       VALUES ($1, $2, 'pending', '2026-12-11', '14:00', 'cash')`,
      [loungeA, playerId],
    ),
    err => /CASH_REQUIRES_COMPLETED_BOOKINGS:1/.test(err.message),
  );

  // 3. Third distinct completed booking at Lounge A unlocks cash at Lounge A
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method, sender_wallet_phone)
     VALUES ($1, $2, 'completed', '2026-12-09', '18:00', 'manual_transfer', '01099998888')`,
    [loungeA, playerId],
  );

  q = await quoteFor(loungeA);
  assert.equal(q.completed_bookings_at_lounge, 3);
  assert.equal(q.remaining_bookings_for_cash, 0);
  assert.equal(q.cash_available, true);

  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method)
     VALUES ($1, $2, 'pending', '2026-12-12', '14:00', 'cash')`,
    [loungeA, playerId],
  );

  // 4. Same player at Lounge B still starts at 0 and cannot pay cash
  q = await quoteFor(loungeB);
  assert.equal(q.completed_bookings_at_lounge, 0);
  assert.equal(q.remaining_bookings_for_cash, 3);
  assert.equal(q.cash_available, false);

  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method)
       VALUES ($1, $2, 'pending', '2026-12-12', '16:00', 'cash')`,
      [loungeB, playerId],
    ),
    err => /CASH_REQUIRES_COMPLETED_BOOKINGS:3/.test(err.message),
  );

  // 5. Lounge with allow_cash_payment = false stays off even with 3+ completed bookings
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method, sender_wallet_phone)
     VALUES
       ($1, $2, 'completed', '2026-12-01', '10:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'completed', '2026-12-02', '10:00', 'manual_transfer', '01099998888'),
       ($1, $2, 'completed', '2026-12-03', '10:00', 'manual_transfer', '01099998888')`,
    [cashOffLounge, playerId],
  );

  q = await quoteFor(cashOffLounge);
  assert.equal(q.completed_bookings_at_lounge, 3);
  assert.equal(q.remaining_bookings_for_cash, 0);
  assert.equal(q.cash_available, false);

  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, status, date, start_time, payment_method)
       VALUES ($1, $2, 'pending', '2026-12-12', '18:00', 'cash')`,
      [cashOffLounge, playerId],
    ),
    err => /CASH_PAYMENT_DISABLED/.test(err.message),
  );

  console.log('PASS cash_unlock_three_completed_per_lounge.test.mjs');
} finally {
  await db.close();
}
