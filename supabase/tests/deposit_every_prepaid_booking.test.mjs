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
      future_deposit_percentage integer NOT NULL DEFAULT 20
        CHECK (future_deposit_percentage >= 0 AND future_deposit_percentage <= 100)
    );

    CREATE FUNCTION private.reservation_deposit_amount(p_total numeric, p_required boolean, p_percentage integer)
    RETURNS numeric LANGUAGE sql IMMUTABLE SET search_path='' AS $body$
      SELECT CASE WHEN p_required THEN round(p_total * p_percentage / 100.0, 2) ELSE 0::numeric END;
    $body$;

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

  console.log('PASS deposit_every_prepaid_booking.test.mjs');
} finally {
  await db.close();
}
