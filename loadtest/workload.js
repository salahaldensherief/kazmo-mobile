import http from 'k6/http'
import { sleep } from 'k6'
import exec from 'k6/execution'
const clientGuards = __ENV.CLIENT_GUARDS === '1'
const n = Number(__ENV.VUS || 150),
  stress = __ENV.MODE === 'stress',
  smoke = __ENV.MODE === 'smoke'
const levels = [25, 50, 100, 200, 400, 800, 1000].filter((x) => x <= n)
if (stress && !levels.includes(n)) levels.push(n)
const stages = stress
  ? levels.flatMap((target) => [
      { target, duration: '10s' },
      { target, duration: '50s' },
    ])
  : smoke
    ? [
        { target: n, duration: '2s' },
        { target: n, duration: '12s' },
      ]
    : [
        { target: n, duration: '5m' },
        { target: n, duration: '10m' },
        { target: 0, duration: '2m' },
      ]
export const options = {
  setupTimeout: '4m',
  discardResponseBodies: false,
  scenarios: {
    mix: {
      executor: 'ramping-vus',
      startVUs: 0,
      stages,
      gracefulRampDown: '2s',
      gracefulStop: '2s',
    },
    race: {
      executor: 'per-vu-iterations',
      exec: 'race',
      vus: 40,
      iterations: 1,
      startTime: stress ? '35s' : smoke ? '6s' : '6m',
      maxDuration: '30s',
    },
  },
}
const base =
    __ENV.REF === 'kazmo-loadtest-20261229-b'
      ? 'http://127.0.0.1:58331'
      : 'http://127.0.0.1:58321',
  id = (i) => '00000000-0000-4000-8000-' + String(i).padStart(12, '0')
const broker = 'http://127.0.0.1:58329/'
export function setup() {
  const r = http.get(broker + __ENV.RUN, {
    timeout: '220s',
    tags: { name: 'signInWithPassword' },
  })
  if (r.status !== 200) throw Error('Local authentication failed: ' + r.status)
  return r.json()
}
let scenario, user
function request(name, p, path, retried = false) {
  if (
    !['kazmo-loadtest-20261229', 'kazmo-loadtest-20261229-b'].includes(
      __ENV.REF,
    ) ||
    ['tgpdexoitemmpruepgyt', 'tmqhncduzlavgqoyjcmn'].includes(__ENV.REF)
  )
    throw Error('target')
  const url =
    base +
    '/rest/v1/' +
    (path || 'rpc/' + (name === 'search' ? 'discover_lounges' : name))
  const opts = {
    headers: {
      apikey: __ENV.ANON,
      Authorization: 'Bearer ' + user.token,
      'Content-Type': 'application/json',
    },
    tags: { name, flow: scenario },
    timeout: '8s',
    redirects: 0,
  }
  const res = path
    ? http.get(url, opts)
    : http.post(url, JSON.stringify(p), opts)
  let data
  try {
    data = res.json()
  } catch {}
  const failed =
    (res.status !== 200 && res.status !== 204) || data?.success === false
  const code = failed
    ? [
        res.status,
        data?.code || data?.error_code || res.error_code || '-',
        String(data?.message || data?.error || res.error || '')
          .replace(/[^a-zA-Z_ ]/g, '')
          .slice(0, 64),
      ].join(':')
    : 'ok'
  console.log(
    [
      Date.now(),
      scenario,
      retried ? name + '_retry' : name,
      res.timings.duration.toFixed(2),
      code,
      exec.instance.vusActive,
    ].join('|'),
  )
  if (
    !retried &&
    __ENV.FIXED === '1' &&
    name === 'acquire_booking_hold' &&
    data?.code === '55P03' &&
    data.message === 'CASHIER_WRITER_BUSY_RETRY'
  ) {
    sleep((50 + Math.floor(Math.random() * 101)) / 1000)
    return request(name, p, path, true)
  }
  return failed ? null : data
}
const date = (i) =>
  new Date(Date.now() + i * 86400000).toISOString().slice(0, 10)
function book(i, race) {
  const room_id = id(race ? 171 : 120 + (i % 50)),
    day = date(race ? 12 : 1 + (Math.floor(i / 50) % 10))
  const hour = race ? Number(__ENV.RACE_HOUR) : 10 + (Math.floor(i / 500) % 10)
  const h = request('acquire_booking_hold', {
    p_room_ids: [room_id],
    p_start_at: day + 'T' + hour + ':00:00',
    p_end_at: day + 'T' + (hour + 1) + ':00:00',
    p_hold_minutes: clientGuards ? 10 : 5,
  })
  if (!h?.hold_token) return
  const q = {
    p_hold_token: h.hold_token,
    p_room_requests: [{ room_id, play_mode: 'single', extra_controllers: 0 }],
    p_extra_items: [],
    p_voucher_code: null,
  }
  const quote = request('quote_my_booking_checkout', q)
  // The measured pressure profile also exercises server-side refusals.
  // CLIENT_GUARDS follows checkout_cubit.dart:532–551 for a room-only request.
  const transfer =
    quote?.activity_quote_id != null &&
    quote?.reservation_deposit?.required === true &&
    quote.reservation_deposit.amount > 0
  const cash =
    quote?.allow_cash_payment === true &&
    quote?.cash_available === true &&
    !transfer
  if (quote && (!clientGuards || cash)) {
    if (quote.activity_quote_id)
      q.p_room_requests[0].activity_quote_id = quote.activity_quote_id
    if (
      request('create_my_booking_checkout', {
        ...q,
        p_payment_method: 'cash',
        p_sender_wallet_phone: null,
        p_receipt_url: null,
      })
    )
      return
  }
  request('release_booking_hold', { p_hold_token: h.hold_token })
}
export function race(users) {
  scenario = 'S3'
  user = users[165 + exec.scenario.iterationInTest]
  book(0, true)
}
export default function (users) {
  const i = exec.vu.idInTest - 1,
    k = i % 20,
    j = exec.scenario.iterationInTest
  const l = 1 + (i % 12),
    p_lounge_id = id(l)
  if (k === 0) {
    scenario = 'S5'
    const staff = Math.floor(i / 20) % 5
    user = users[staff]
    const p = { p_lounge_id: id(staff + 1) }
    request('get_live_bookings_with_items', p)
    request('get_active_lounge_requests_page', {
      ...p,
      p_page: 1,
      p_page_size: 20,
    })
    request('get_lounge_live_shift_overview', p)
    sleep(30)
  } else if (k <= 2) {
    scenario = 'S4'
    const a = (Math.floor(i / 20) * 2 + k - 1) % 20
    user = users[5 + a]
    const p_booking_id = id(1100 + a)
    request('get_active_session_details', { p_booking_id })
    request('quote_booking_extension', {
      p_booking_id,
      p_requested_minutes: 30,
    })
    if (__ITER === 0)
      request('place_canteen_order', {
        p_booking_id,
        p_items: [{ extra_id: id(1001 + Math.floor(a / 6)), quantity: 1 }],
      })
    sleep(30)
  } else if (k <= 7) {
    scenario = 'S2'
    user =
      users[
        25 +
          ((clientGuards ? Math.floor(i / 20) * 5 + k - 3 : i + __ITER * 7) %
            140)
      ]
    book(j, false)
    sleep(15)
  } else {
    scenario = 'S1'
    user = users[25 + (i % 140)]
    const d = {
      p_lat: null,
      p_lng: null,
      p_city: null,
      p_search_query: null,
      p_category_ids: null,
      p_sort_type: 'nearest',
      p_is_open_only: false,
      p_limit: 20,
      p_offset: 0,
    }
    request('discover_lounges', d)
    request('promotions', null, 'promotions?select=*&is_active=eq.true')
    request('get_available_cities', {})
    request('get_user_points_balance', { p_user_id: user.id })
    request('search', { ...d, p_search_query: 'Arena' }, null)
    request(
      'lounge',
      null,
      'lounges?select=*&id=eq.' +
        p_lounge_id +
        '&status=eq.active&is_active=eq.true',
    )
    request('get_room_slots_with_prices', {
      p_room_id: id(100 + (l - 1) * 6),
      p_date: date(2),
    })
    sleep(10)
  }
}
