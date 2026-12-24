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
      'expired',
      'no_show'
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

    CREATE TABLE public.profiles (
      id uuid PRIMARY KEY,
      full_name text
    );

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
      updated_at timestamptz DEFAULT now()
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
      payment_status text NOT NULL DEFAULT 'unpaid',
      deposit_paid boolean NOT NULL DEFAULT false,
      deposit_amount numeric NOT NULL DEFAULT 0,
      total_price numeric NOT NULL DEFAULT 100,
      cancellation_reason text,
      cancelled_at timestamptz,
      cancelled_by uuid,
      updated_at timestamptz DEFAULT now()
    );

    CREATE TABLE public.notifications (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      user_id uuid,
      title text,
      body text,
      type text,
      data jsonb DEFAULT '{}'::jsonb,
      created_at timestamptz DEFAULT now()
    );
  `);

  await db.exec(
    await read('../migrations/20261224170000_full_refund_credit_ledger_and_active_cap.sql'),
  );

  const playerId = '11111111-1111-1111-1111-111111111111';
  const staffId = '99999999-9999-9999-9999-999999999999';
  const loungeId = '22222222-2222-2222-2222-222222222221';
  const roomId = '33333333-3333-3333-3333-333333333331';

  await db.query(`INSERT INTO public.profiles (id, full_name) VALUES ($1, 'أحمد علي')`, [playerId]);
  await db.query(`INSERT INTO public.lounges (id, name) VALUES ($1, 'صالة النجوم')`, [loungeId]);
  await db.query(`INSERT INTO public.rooms (id, lounge_id, status) VALUES ($1, $2, 'reserved')`, [roomId, loungeId]);

  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [playerId]);

  // 1. Active bookings cap = 2: third simultaneous active booking is refused
  const b1 = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, status, date, start_time, payment_status, deposit_paid, deposit_amount, total_price)
       VALUES ($1, $2, $3, 'pending', '2030-05-01', '14:00', 'partial', true, 25, 100) RETURNING id`,
      [loungeId, roomId, playerId],
    )
  ).rows[0].id;

  const b2 = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, status, date, start_time, payment_status, deposit_paid, deposit_amount, total_price)
       VALUES ($1, $2, $3, 'upcoming', '2030-05-02', '16:00', 'paid', true, 20, 120) RETURNING id`,
      [loungeId, roomId, playerId],
    )
  ).rows[0].id;

  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, status, date, start_time)
       VALUES ($1, $2, $3, 'upcoming', '2030-05-03', '18:00')`,
      [loungeId, roomId, playerId],
    ),
    err => /ACTIVE_BOOKINGS_CAP_REACHED:2/.test(err.message),
  );

  // 2. Cancelling deposit-paid pending booking (cash_at_lounge) creates refund request for exact deposit (25)
  const cancel1 = (
    await db.query(`SELECT public.cancel_my_booking($1, 'تغيرت الخطة', 'cash_at_lounge') AS r`, [b1])
  ).rows[0].r;
  assert.equal(cancel1.status, 'cancelled');
  assert.equal(Number(cancel1.refund_amount), 25);
  assert.equal(cancel1.refund_status, 'pending_cashier_confirmation');
  assert.equal(cancel1.refund_method, 'cash_at_lounge');

  // After cancelling 1, player can book again (now 2 active: b2 + b3)
  const b3 = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, room_id, user_id, status, date, start_time, payment_status, total_price)
       VALUES ($1, $2, $3, 'upcoming', '2030-05-04', '18:00', 'paid', 80) RETURNING id`,
      [loungeId, roomId, playerId],
    )
  ).rows[0].id;

  // 3. Cashier loop: sees question immediately, 'no' keeps open, re-appears on new shift, 'yes' closes + notifies
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [staffId]);
  let list = (
    await db.query(`SELECT public.list_pending_lounge_refund_requests($1, false) AS res`, [loungeId])
  ).rows[0].res;
  assert.equal(list.reprompt_interval_minutes, 30);
  assert.equal(list.items.length, 1);
  assert.equal(list.items[0].due_for_prompt, true);
  assert.equal(Number(list.items[0].amount), 25);
  assert.equal(list.items[0].customer_name, 'أحمد علي');

  // Answer 'no' -> stays open, not due immediately, DUE on new shift
  await db.query(`SELECT public.respond_to_refund_request($1, 'no')`, [cancel1.refund_request_id]);
  list = (
    await db.query(`SELECT public.list_pending_lounge_refund_requests($1, false) AS res`, [loungeId])
  ).rows[0].res;
  assert.equal(list.items.length, 1);
  assert.equal(list.items[0].due_for_prompt, false);

  const newShiftList = (
    await db.query(`SELECT public.list_pending_lounge_refund_requests($1, true) AS res`, [loungeId])
  ).rows[0].res;
  assert.equal(newShiftList.items[0].due_for_prompt, true);

  // Answer 'yes' -> closes as 'returned', records staff, sends player notification naming amount & lounge
  const yesRes = (
    await db.query(`SELECT public.respond_to_refund_request($1, 'yes') AS res`, [cancel1.refund_request_id])
  ).rows[0].res;
  assert.equal(yesRes.status, 'returned');
  assert.equal(yesRes.resolved_by, staffId);

  const notifsAfterYes = (
    await db.query(`SELECT title, body, type FROM public.notifications WHERE user_id = $1`, [playerId])
  ).rows;
  assert.equal(notifsAfterYes.length, 1);
  assert.equal(notifsAfterYes[0].type, 'booking_refund_returned');
  assert.match(notifsAfterYes[0].body, /25\.00/);
  assert.match(notifsAfterYes[0].body, /صالة النجوم/);

  // 4. Cancelling fully paid booking (lounge_credit) settles immediately & creates traceable credit (120)
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [playerId]);
  const cancel2 = (
    await db.query(`SELECT public.cancel_my_booking($1, 'ظرف طارئ', 'lounge_credit') AS r`, [b2])
  ).rows[0].r;
  assert.equal(Number(cancel2.refund_amount), 120);
  assert.equal(cancel2.refund_status, 'settled_by_credit');
  assert.equal(Number(cancel2.credit_balance_after), 120);

  // Applying credit to a 100 EGP booking deducts 100 and leaves 20 EGP balance
  const applied = (
    await db.query(
      `SELECT public.apply_player_lounge_credit_to_booking($1, $2, $3, 100) AS r`,
      [playerId, loungeId, b3],
    )
  ).rows[0].r;
  assert.equal(Number(applied.applied), 100);
  assert.equal(Number(applied.balance_after), 20);
  assert.equal(Number(applied.payable_after_credit), 0);

  // 5. Rejecting a cash refund request closes as 'rejected' WITHOUT sending money-back notification
  const cancel3 = (
    await db.query(`SELECT public.cancel_my_booking($1, 'إلغاء', 'cash_at_lounge') AS r`, [b3])
  ).rows[0].r;
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [staffId]);
  const rejRes = (
    await db.query(
      `SELECT public.respond_to_refund_request($1, 'reject', 'لم يتم استلام التحويل') AS res`,
      [cancel3.refund_request_id],
    )
  ).rows[0].res;
  assert.equal(rejRes.status, 'rejected');

  const notifsAfterReject = (
    await db.query(`SELECT count(*)::int AS c FROM public.notifications WHERE user_id = $1`, [playerId])
  ).rows[0].c;
  assert.equal(notifsAfterReject, 1);

  console.log('PASS full_refund_credit_ledger_and_active_cap.test.mjs');
} finally {
  await db.close();
}
