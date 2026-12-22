// Run from the mobile repository root with Node and @electric-sql/pglite 0.6.4.
// This disposable in-memory fixture never reads environment credentials or contacts a server.
import { PGlite } from "@electric-sql/pglite";
import { readFileSync } from "node:fs";
import assert from "node:assert/strict";
const db = new PGlite();
const file = (n) => readFileSync("supabase/migrations/" + n + ".sql", "utf8");
const room = "'00000000-0000-0000-0000-000000000002'";
const actor = "'00000000-0000-0000-0000-000000000001'";
await db.exec(`create role authenticated;create role service_role;create role supabase_auth_admin;create role anon;
create schema private;create schema auth;
create function auth.uid() returns uuid language sql as 'select ''00000000-0000-0000-0000-000000000001''::uuid';
create table auth.users(id uuid);
create table profiles(id uuid,is_active boolean,is_banned boolean,full_name text,phone text);
create table lounges(id uuid,allow_open_time_sessions boolean,open_time_hourly_rate numeric,timezone text,status text default 'active',is_active bool default true);
create table rooms(id uuid,lounge_id uuid,status text,is_available bool,open_time_enabled bool,open_time_custom_hourly_rate numeric,open_time_minimum_minutes int,open_time_rounding_minutes int,open_time_buffer_before_booking_minutes int,name_ar text,name_en text,name text,updated_at timestamptz,is_active bool default true);
create type booking_status as enum ('pending','upcoming','in_progress','completed');
create table bookings(id uuid default gen_random_uuid(), user_id uuid,lounge_id uuid,room_id uuid,room_name text,user_name text,user_phone text,date date,start_time text,end_time text,duration_minutes int,status booking_status,payment_status text,payment_method text,play_mode text,room_price numeric,total_price numeric,is_open_time bool,open_time_started_at timestamptz,open_time_pricing_snapshot jsonb,created_at timestamptz,updated_at timestamptz,booking_period tsrange,expires_at timestamptz);
create table booking_holds(room_id uuid,released_at timestamptz,expires_at timestamptz,start_at timestamp,end_at timestamp);
insert into auth.users values (${actor});insert into profiles values (${actor},true,false,'Test',null);
insert into lounges values (${actor},true,75,'UTC');
insert into rooms values (${room},${actor},'available',true,true,null,30,15,15);
`);
await db.exec(
  file("20261010134409_eligible_booking_hold_and_checkout_actor").split(
    "DO $migration$",
  )[0] + "\nCOMMIT;",
);
const migration = file("20261222103808_guard_mobile_open_time_eligibility");
await assert.rejects(db.exec(migration), /OPEN_TIME_PREREQUISITES_MISSING/);
await db.exec("rollback");
const original = file("20261215120000_open_time_lounge_rate_and_running_bill");
await db.exec(
  original.slice(
    original.indexOf(
      "CREATE OR REPLACE FUNCTION public.create_my_open_time_booking(",
    ),
    original.indexOf("-- 5. Include server-computed"),
  ),
);
await db.exec(migration);
assert.deepEqual(
  (
    await db.query(
      "select has_function_privilege('anon','public.create_my_open_time_booking(uuid,text)','execute') as anon,has_function_privilege('authenticated','public.create_my_open_time_booking(uuid,text)','execute') as member",
    )
  ).rows[0],
  { anon: false, member: true },
);

const run = () =>
  db.query("select public.create_my_open_time_booking(" + room + ") as result");
const hold = (m) =>
  `insert into booking_holds values (${room},null,now()+interval '5 minutes',now()+interval '${m} minutes',now()+interval '90 minutes')`;
const cases = [
  ["update profiles set is_banned=true", "Active account required"],
  ["update lounges set allow_open_time_sessions=false", "OPEN_TIME_DISABLED"],
  ["update lounges set status='suspended'", "OPEN_TIME_DISABLED"],
  ["update rooms set status='deleted'", "Room is not available"],
  ["update rooms set is_active=false", "Room is not available"],
  ["update rooms set open_time_enabled=null", "OPEN_TIME_DISABLED"],
  ["update rooms set is_available=false", "Room is not available"],
  ["update lounges set open_time_hourly_rate=0", "OPEN_TIME_RATE_NOT_SET"],
  [
    `insert into bookings(room_id,status) values (${room},'in_progress')`,
    "active session",
  ],
  [
    `insert into bookings(room_id,status,booking_period) values (${room},'upcoming',tsrange(localtimestamp-interval '1 hour',localtimestamp+interval '1 hour'))`,
    "ROOM_ALREADY_BOOKED",
  ],
  [hold(-1), "ROOM_HELD"],
  [hold(35), "NEXT_BOOKING_TOO_SOON"],
  [hold(60), "cutoff"],
  [hold(-1) + ";update booking_holds set released_at=now()", "ok"],
  [hold(-1) + ";update booking_holds set expires_at=now()", "ok"],
  [
    `insert into bookings(room_id,status,date,start_time) select ${room},'upcoming',t::date,t::time::text from (select localtimestamp+interval '35 minutes' t) x`,
    "NEXT_BOOKING_TOO_SOON",
  ],
  ["update rooms set open_time_custom_hourly_rate=90", "custom"],
];
for (const [seed, expected] of cases) {
  await db.exec("begin;" + seed + ";set local role authenticated");
  try {
    if (["cutoff", "ok", "custom"].includes(expected)) {
      const {
        rows: [{ result: r }],
      } = await run();
      assert.equal(r.success, true);
      assert.equal(r.hourly_rate, expected === "custom" ? 90 : 75);
      if (expected === "cutoff")
        assert.ok(
          Math.abs(
            Date.parse(r.must_end_by + "Z") -
              Date.parse(r.started_at) -
              2700000,
          ) < 3000,
        );
      else assert.equal(r.must_end_by, null);
      await db.exec("reset role");
      assert.equal(
        (
          await db.query(
            "select count(*) as n from bookings where is_open_time and payment_status='unpaid' and total_price=0",
          )
        ).rows[0].n,
        1,
      );
    } else await assert.rejects(run, new RegExp(expected));
    console.log("PASS", expected);
  } finally {
    await db.exec("rollback");
  }
}
await db.close();
