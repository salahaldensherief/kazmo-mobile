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

    CREATE OR REPLACE FUNCTION auth.uid() RETURNS uuid LANGUAGE sql STABLE AS $$
      SELECT NULLIF(current_setting('request.jwt.claim.sub', true), '')::uuid
    $$;

    CREATE OR REPLACE FUNCTION public.is_super_admin() RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT false
    $$;

    CREATE OR REPLACE FUNCTION public.has_lounge_permission(p_lounge_id uuid, p_permission text)
    RETURNS boolean LANGUAGE sql STABLE AS $$
      SELECT false
    $$;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      allow_cash_payment boolean DEFAULT true,
      require_prepaid_first_time boolean DEFAULT false,
      require_deposit_for_future boolean DEFAULT true,
      vodafone_cash_number text,
      wallet_number text,
      instapay_account text,
      instapay_handle text
    );

    CREATE TABLE public.shifts (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      status text NOT NULL,
      closed_at timestamptz
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      user_id uuid NOT NULL,
      payment_method text NOT NULL,
      sender_wallet_phone text,
      is_first_booking boolean DEFAULT false,
      confirmation_status text DEFAULT 'confirmed',
      deposit_required boolean DEFAULT false,
      deposit_paid boolean DEFAULT false,
      deposit_amount numeric DEFAULT 0,
      total_price numeric DEFAULT 100,
      selected_activity_id uuid,
      pricing_snapshot jsonb
    );
  `);

  await db.exec(
    await read('../migrations/20261224120000_booking_payment_destination_guard.sql'),
  );

  await db.exec(`
    CREATE TRIGGER trg_bookings_validate_payment_policy
      BEFORE INSERT OR UPDATE OF lounge_id, payment_method, sender_wallet_phone, is_first_booking
      ON public.bookings
      FOR EACH ROW
      EXECUTE FUNCTION public.validate_booking_payment_policy();
  `);

  const userId = '11111111-1111-1111-1111-111111111111';
  const unconfiguredLoungeId = '22222222-2222-2222-2222-222222222221';
  const configuredLoungeId = '22222222-2222-2222-2222-222222222222';
  const instapayOnlyLoungeId = '22222222-2222-2222-2222-222222222223';

  await db.query(
    `INSERT INTO public.lounges (id, name, allow_cash_payment, require_prepaid_first_time, vodafone_cash_number, wallet_number, instapay_account, instapay_handle)
     VALUES
       ($1, 'Unconfigured Lounge', true, false, '', '   ', NULL, ''),
       ($2, 'Wallet Lounge', true, false, '01012345678', NULL, NULL, NULL),
       ($3, 'InstaPay Lounge', true, false, NULL, NULL, NULL, 'lounge@instapay')`,
    [unconfiguredLoungeId, configuredLoungeId, instapayOnlyLoungeId],
  );

  await db.query(
    `INSERT INTO public.shifts (lounge_id, status, closed_at)
     VALUES ($1, 'open', NULL), ($2, 'open', NULL)`,
    [unconfiguredLoungeId, configuredLoungeId],
  );

  // 1. validate_booking_payment_policy rejects manual_transfer when lounge has no destination
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, payment_method, sender_wallet_phone)
       VALUES ($1, $2, 'manual_transfer', '01099998888')`,
      [unconfiguredLoungeId, userId],
    ),
    err => {
      assert.match(err.message, /LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED/);
      return true;
    },
  );

  // 2. validate_booking_payment_policy allows cash on unconfigured lounge when cash is enabled
  const cashInsert = await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, payment_method, total_price)
     VALUES ($1, $2, 'cash', 120)
     RETURNING id`,
    [unconfiguredLoungeId, userId],
  );
  const unconfiguredBookingId = cashInsert.rows[0].id;

  // 3. validate_booking_payment_policy allows manual_transfer on wallet-configured lounge
  const transferInsert = await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, payment_method, sender_wallet_phone, total_price)
     VALUES ($1, $2, 'manual_transfer', '01099998888', 150)
     RETURNING id`,
    [configuredLoungeId, userId],
  );
  const configuredBookingId = transferInsert.rows[0].id;

  // 4. validate_booking_payment_policy allows manual_transfer on instapay_handle-only lounge
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, payment_method, sender_wallet_phone, total_price)
     VALUES ($1, $2, 'manual_transfer', 'player@instapay', 150)`,
    [instapayOnlyLoungeId, userId],
  );

  // 5. get_booking_payment_destination returns explicit LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED
  await db.query(`SELECT set_config('request.jwt.claim.sub', $1, false)`, [userId]);
  const unconfiguredDest = (
    await db.query(`SELECT public.get_booking_payment_destination($1) AS res`, [
      unconfiguredBookingId,
    ])
  ).rows[0].res;

  assert.equal(unconfiguredDest.can_pay, false);
  assert.equal(unconfiguredDest.has_payment_destination, false);
  assert.equal(unconfiguredDest.reason, 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED');
  assert.equal(unconfiguredDest.error_code, 'LOUNGE_PAYMENT_DESTINATION_NOT_CONFIGURED');
  assert.equal(
    unconfiguredDest.message_ar,
    'لم تُكمل الصالة إعداد بيانات الدفع بعد، ولا يمكنها استقبال التحويلات حالياً.',
  );
  assert.equal(unconfiguredDest.message_en, undefined);

  // 6. get_booking_payment_destination succeeds when lounge has a destination configured
  const configuredDest = (
    await db.query(`SELECT public.get_booking_payment_destination($1) AS res`, [
      configuredBookingId,
    ])
  ).rows[0].res;

  assert.equal(configuredDest.can_pay, true);
  assert.equal(configuredDest.has_payment_destination, true);
  assert.equal(configuredDest.vodafone_cash_number, '01012345678');
  assert.equal(Number(configuredDest.amount_due), 150);

  // 7. anon cannot execute get_booking_payment_destination
  const anonPriv = (
    await db.query(
      `SELECT pg_catalog.has_function_privilege('anon', 'public.get_booking_payment_destination(uuid)', 'EXECUTE') AS allowed`,
    )
  ).rows[0].allowed;
  assert.equal(anonPriv, false);

  // 8. Dec 15 no-deposit activity exemption is preserved: an activity
  //    manual_transfer booking without sender_wallet_phone is accepted when the
  //    lounge has require_deposit_for_future = false.
  const activityId = '44444444-4444-4444-4444-444444444444';
  await db.query(
    `INSERT INTO public.lounges (id, name, allow_cash_payment, require_prepaid_first_time, require_deposit_for_future, wallet_number)
     VALUES ($1, 'No-Deposit Activity Lounge', true, false, false, '01012345678')`,
    ['22222222-2222-2222-2222-222222222224'],
  );
  await db.query(
    `INSERT INTO public.bookings
       (lounge_id, user_id, payment_method, sender_wallet_phone, selected_activity_id, is_first_booking)
     VALUES ($1, $2, 'manual_transfer', NULL, $3, false)`,
    ['22222222-2222-2222-2222-222222222224', userId, activityId],
  );

  // Still rejected when the lounge requires a deposit.
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings
         (lounge_id, user_id, payment_method, sender_wallet_phone, selected_activity_id, is_first_booking)
       VALUES ($1, $2, 'manual_transfer', NULL, $3, false)`,
      [configuredLoungeId, userId, activityId],
    ),
    err => /sender_wallet_phone is required for manual_transfer/.test(err.message),
  );

  console.log('PASS booking_payment_destination_guard.test.mjs');
} finally {
  await db.close();
}
