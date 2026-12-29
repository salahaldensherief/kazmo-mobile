// Verify the same auth, visibility and exclusion invariants after each run.
const { createClient } = require('@supabase/supabase-js')
const { env, sql, guard, verifyLocalDatabase } = require('./local.cjs')
const assert = require('node:assert/strict')
const key = (n) => '00000000-0000-4000-8000-' + String(n).padStart(12, '0')
async function check() {
  verifyLocalDatabase()
  guard()
  const client = createClient(env.API_URL, env.ANON_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  })
  const { error } = await client.auth.signInWithPassword({
    email: 'vu5@kazmo-loadtest.test',
    password: env.PASSWORD,
  })
  if (error) throw Error('Fixture authentication failed')
  const { data, error: readError } = await client
    .from('bookings')
    .select('id')
    .in('id', [key(1100), key(1101)])
  if (readError) throw Error('Fixture booking read failed')
  assert.equal(
    data.length,
    1,
    'A player should only see their own seeded booking',
  )
  assert.equal(data[0].id, key(1100))
  const hour = Number(process.env.RACE_HOUR || 14)
  if (!Number.isInteger(hour) || hour < 10 || hour > 21)
    throw Error('Invalid race hour')
  const counts = sql(`
    select (select count(*) from profiles),
           (select count(*) from lounges where is_active),
           (select count(*) from rooms where is_active),
           (select count(*) from room_activities),
           (select count(*) from shifts where status='open'),
           (select count(*) from bookings where room_id='${key(171)}'
              and start_time=make_time(${hour},0,0) and status not in ('cancelled','rejected')),
           (select count(*) from bookings b join bookings c on b.id<c.id and b.room_id=c.room_id
              and b.cashier_capacity_period && c.cashier_capacity_period
              where b.status not in ('cancelled','rejected') and c.status not in ('cancelled','rejected'));
  `)
  assert.equal(counts, '205|12|72|72|12|1|0')
  console.log(
    'Player visibility OK; profiles|lounges|rooms|activities|shifts|race winners|overlaps',
    counts,
  )
}
check().catch((e) => {
  console.error(e.message.slice(0, 150))
  process.exitCode = 1
})
