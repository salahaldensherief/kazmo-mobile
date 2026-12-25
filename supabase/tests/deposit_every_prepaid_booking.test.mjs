import {createFixtureDatabase} from './runtime/database.mjs';
import {readFile} from 'node:fs/promises';
import assert from 'node:assert/strict';

const db = await createFixtureDatabase();
const read = path => readFile(new URL(path, import.meta.url), 'utf8');

try {
  await db.exec(`
    CREATE SCHEMA IF NOT EXISTS private;
    CREATE ROLE anon;
    CREATE ROLE authenticated;

    CREATE TABLE public.lounges (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      name text NOT NULL,
      timezone text DEFAULT 'Africa/Cairo',
      require_deposit_for_future boolean NOT NULL DEFAULT false,
      require_prepaid_first_time boolean NOT NULL DEFAULT false,
      future_deposit_percentage integer NOT NULL DEFAULT 20
        CHECK (future_deposit_percentage >= 0 AND future_deposit_percentage <= 100)
    );

    CREATE TABLE public.profiles (
      id uuid PRIMARY KEY,
      completed_bookings_count integer DEFAULT 0
    );

    CREATE TABLE public.bookings (
      id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
      lounge_id uuid NOT NULL REFERENCES public.lounges(id),
      user_id uuid,
      payment_method text NOT NULL DEFAULT 'manual_transfer',
      sender_wallet_phone text,
      is_first_booking boolean DEFAULT false,
      selected_activity_id uuid,
      deposit_required boolean DEFAULT false,
      pricing_snapshot jsonb DEFAULT '{}'::jsonb
    );

    CREATE FUNCTION private.reservation_deposit_amount(p_total numeric, p_required boolean, p_percentage integer)
    RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path='' AS $body$
      SELECT CASE WHEN p_required THEN round(p_total * p_percentage / 100.0, 2) ELSE 0::numeric END;
    $body$;

    -- Preimage of fn_validate_and_clamp_booking_price's activity snapshot
    -- (as produced by 20261101154501 + 20261102170051).
    CREATE FUNCTION public.fn_validate_and_clamp_booking_price() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN
      IF TG_OP='INSERT' AND NEW.selected_activity_id IS NOT NULL THEN
        NEW.pricing_snapshot:=NEW.pricing_snapshot || jsonb_build_object('payment_after_play_allowed',
       (SELECT l.require_deposit_for_future IS FALSE AND
          (l.require_prepaid_first_time IS FALSE OR COALESCE((SELECT completed_bookings_count FROM public.profiles WHERE id=NEW.user_id),0)>0)
        FROM public.lounges l WHERE l.id=NEW.lounge_id), 'reservation_deposit_policy',
          (SELECT jsonb_build_object('required',l.require_deposit_for_future,'percentage',l.future_deposit_percentage)
           FROM public.lounges l WHERE l.id=NEW.lounge_id));
      END IF;
      RETURN NEW;
    END; $$;

    -- Preimage of validate_booking_payment_policy's Dec 15 activity exemption.
    CREATE FUNCTION public.validate_booking_payment_policy() RETURNS trigger LANGUAGE plpgsql AS $$
    BEGIN
      IF NEW.payment_method = 'manual_transfer'
         AND NULLIF(btrim(NEW.sender_wallet_phone), '') IS NULL
         AND NOT (NEW.selected_activity_id IS NOT NULL AND (
           (TG_OP='INSERT' AND EXISTS(SELECT 1 FROM public.lounges l WHERE l.id=NEW.lounge_id
             AND l.require_deposit_for_future IS FALSE
             AND (l.require_prepaid_first_time IS FALSE OR NOT NEW.is_first_booking)))
           OR (TG_OP='UPDATE' AND OLD.deposit_required IS FALSE
             AND OLD.pricing_snapshot->'reservation_deposit_policy'->>'required'='false'))) THEN
        RAISE EXCEPTION 'sender_wallet_phone is required for manual_transfer';
      END IF;
      RETURN NEW;
    END; $$;

    INSERT INTO public.lounges (id, name, require_deposit_for_future, future_deposit_percentage)
    VALUES
      ('22222222-2222-2222-2222-222222222221', 'Legacy False Lounge', false, 20),
      ('22222222-2222-2222-2222-222222222222', 'Custom 30% Lounge', false, 30);
  `);

  await db.exec(
    await read('../migrations/20261224150000_deposit_applies_to_every_prepaid_booking.sql'),
  );

  // 1. Existing lounges are backfilled to require_deposit_for_future = true
  const rows = (
    await db.query(
      `SELECT id, require_deposit_for_future, future_deposit_percentage FROM public.lounges ORDER BY id`,
    )
  ).rows;
  assert.equal(rows[0].require_deposit_for_future, true);
  assert.equal(rows[0].future_deposit_percentage, 20);
  assert.equal(rows[1].require_deposit_for_future, true);
  assert.equal(rows[1].future_deposit_percentage, 30);

  // 2. New lounge defaults to require_deposit_for_future = true and percentage = 20
  const inserted = (
    await db.query(
      `INSERT INTO public.lounges (name) VALUES ('New Lounge')
       RETURNING require_deposit_for_future, future_deposit_percentage`,
    )
  ).rows[0];
  assert.equal(inserted.require_deposit_for_future, true);
  assert.equal(inserted.future_deposit_percentage, 20);

  // 3. Same-day booking (even 65 minutes from now, NOT > 2 hours) requires deposit
  const sameDayStart = (
    await db.query(
      `SELECT to_char((now() AT TIME ZONE 'Africa/Cairo') + interval '65 minutes', 'YYYY-MM-DD"T"HH24:MI:SS') AS s`,
    )
  ).rows[0].s;

  const quoteRes = (
    await db.query(
      `SELECT private.checkout_reservation_deposit($1::jsonb) AS dep`,
      [
        JSON.stringify({
          lounge_id: '22222222-2222-2222-2222-222222222221',
          start_at: sameDayStart,
          voucher_discount: 0,
          extras_total: 0,
          final_total: 100,
          rooms: [{room_id: '33333333-3333-3333-3333-333333333331', discounted_subtotal: 100}],
        }),
      ],
    )
  ).rows[0].dep;

  assert.equal(quoteRes.required, true);
  assert.equal(quoteRes.percentage, 20);
  assert.equal(Number(quoteRes.amount), 20);
  assert.equal(Number(quoteRes.remaining_at_lounge), 80);

  // 4. Custom 30% lounge deducts 30 from 200 -> 140 remaining
  const customRes = (
    await db.query(
      `SELECT private.checkout_reservation_deposit($1::jsonb) AS dep`,
      [
        JSON.stringify({
          lounge_id: '22222222-2222-2222-2222-222222222222',
          start_at: sameDayStart,
          voucher_discount: 0,
          extras_total: 0,
          final_total: 200,
          rooms: [{room_id: '33333333-3333-3333-3333-333333333331', discounted_subtotal: 200}],
        }),
      ],
    )
  ).rows[0].dep;

  assert.equal(customRes.required, true);
  assert.equal(customRes.percentage, 30);
  assert.equal(Number(customRes.amount), 60);
  assert.equal(Number(customRes.remaining_at_lounge), 140);

  // 5. An activity-only quote keeps the no-deposit activity path (required=false)
  const activityQuote = (
    await db.query(
      `SELECT private.checkout_reservation_deposit($1::jsonb) AS dep`,
      [
        JSON.stringify({
          lounge_id: '22222222-2222-2222-2222-222222222221',
          start_at: sameDayStart,
          voucher_discount: 0,
          extras_total: 0,
          final_total: 100,
          rooms: [{
            room_id: '33333333-3333-3333-3333-333333333331',
            discounted_subtotal: 100,
            activity_id: '44444444-4444-4444-4444-444444444444',
          }],
        }),
      ],
    )
  ).rows[0].dep;
  assert.equal(activityQuote.required, false);
  assert.equal(Number(activityQuote.amount), 0);
  assert.equal(Number(activityQuote.remaining_at_lounge), 100);

  // 6. The activity snapshot keeps payment_after_play_allowed = true and
  //    reservation_deposit_policy.required = false after the backfill.
  await db.exec(`
    CREATE TRIGGER trg_validate_and_clamp_booking_price
      BEFORE INSERT ON public.bookings
      FOR EACH ROW EXECUTE FUNCTION public.fn_validate_and_clamp_booking_price();
    CREATE TRIGGER trg_bookings_validate_payment_policy
      BEFORE INSERT ON public.bookings
      FOR EACH ROW EXECUTE FUNCTION public.validate_booking_payment_policy();
  `);

  const activityId = '44444444-4444-4444-4444-444444444444';
  const userId = '11111111-1111-1111-1111-111111111111';
  const snapshot = (
    await db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, selected_activity_id, payment_method, sender_wallet_phone)
       VALUES ($1, $2, $3, 'manual_transfer', '01099998888')
       RETURNING pricing_snapshot`,
      ['22222222-2222-2222-2222-222222222221', userId, activityId],
    )
  ).rows[0].pricing_snapshot;
  assert.equal(snapshot.payment_after_play_allowed, true);
  assert.equal(snapshot.reservation_deposit_policy.required, false);

  // 7. Dec 15 activity exemption is preserved after the backfill: an activity
  //    manual_transfer booking without sender_wallet_phone is accepted.
  await db.query(
    `INSERT INTO public.bookings (lounge_id, user_id, selected_activity_id, payment_method, sender_wallet_phone)
     VALUES ($1, $2, $3, 'manual_transfer', NULL)`,
    ['22222222-2222-2222-2222-222222222221', userId, activityId],
  );

  // An ordinary manual_transfer booking without sender_wallet_phone is still rejected.
  await assert.rejects(
    db.query(
      `INSERT INTO public.bookings (lounge_id, user_id, payment_method, sender_wallet_phone)
       VALUES ($1, $2, 'manual_transfer', NULL)`,
      ['22222222-2222-2222-2222-222222222221', userId],
    ),
    err => /sender_wallet_phone is required for manual_transfer/.test(err.message),
  );

  console.log('PASS deposit_every_prepaid_booking.test.mjs');
} finally {
  await db.close();
}
