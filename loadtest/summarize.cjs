const fs = require('node:fs')
const dir = process.argv[2]
const read = (name) =>
  fs
    .readFileSync(dir + '/' + name, 'utf8')
    .trim()
    .split(/\r?\n/)
const start = Number(read('start')[0])
const stress = dir.endsWith('stress')
const run = fs.existsSync(dir + '/run.json')
  ? JSON.parse(read('run.json').join(''))
  : {}
const targetVus = run.n || (stress ? 1000 : dir.endsWith('smoke') ? 20 : 150)
const levels = [25, 50, 100, 200, 400, 800, 1000].filter((x) => x <= targetVus)
if (!levels.includes(targetVus)) levels.push(targetVus)
const groups = new Map(),
  errors = new Map()
const summary = {
  start,
  run,
  steps: {},
  endpoints: {},
  errors: [],
  db: {},
  rt: {},
}
function record(key, t, flow, name, lat, code, vus) {
  if (!groups.has(key))
    groups.set(key, { values: [], denied: 0, fail: 0, first: null })
  const g = groups.get(key)
  g.values.push(lat)
  if (code === 'ok') return
  const denied =
    /Slot is |CASH_ACTIVE_BOOKING_LIMIT_REACHED|BOOKING_HOLD_CONFLICT|MAX_ACTIVE_BOOKINGS|BOOKING_SLOT_UNAVAILABLE/.test(
      code,
    )
  if (denied) g.denied++
  else {
    g.fail++
    if (!g.first) g.first = { second: t, flow, name, code, vus }
  }
}
for (const row of read('requests.log')) {
  const [ms, flow, name, lat, code, vus] = row.split('|')
  if (!vus) continue
  const t = Math.floor((Number(ms) - start) / 1000)
  const step = stress
    ? levels[Math.min(levels.length - 1, Math.max(0, Math.floor(t / 60)))]
    : dir.endsWith('smoke')
      ? 20
      : targetVus
  for (const key of [step + ':' + flow, step + ':all', 'endpoint:' + name])
    record(key, t, flow, name, Number(lat), code, Number(vus))
  if (!stress && t >= 300 && t < 900)
    record('hold:' + flow, t, flow, name, Number(lat), code, Number(vus))
  if (code !== 'ok') {
    const label = step + ' ' + flow + ' ' + name + ' ' + code
    errors.set(label, (errors.get(label) || 0) + 1)
  }
}
for (const [key, g] of groups) {
  const [step, name] = key.split(':')
  const a = g.values.sort((x, y) => x - y),
    n = a.length
  const seconds =
    step === 'hold'
      ? 600
      : stress
        ? step === 'endpoint'
          ? 60 * levels.length
          : 60
        : dir.endsWith('smoke')
          ? 14
          : 1020
  const out = {
    n,
    errorPct: +((100 * g.fail) / n).toFixed(4),
    successRps: +((n - g.fail - g.denied) / seconds).toFixed(3),
    p: [0.5, 0.95, 0.99].map((p) => a[Math.ceil(n * p) - 1]),
    fail: g.fail,
    denied: g.denied,
    rps: +(n / seconds).toFixed(3),
    first: g.first,
  }
  if (step === 'endpoint') summary.endpoints[name] = out
  else (summary.steps[step] ??= {})[name] = out
}
summary.errors = Object.fromEntries(errors)
for (const row of read('db.csv')) {
  const [ms, active, locks, tx, clients, bytes] = row.split(',').map(Number)
  if (ms < start || !bytes) continue
  const step = stress
    ? levels[Math.min(levels.length - 1, Math.floor((ms - start) / 60000))]
    : targetVus
  const g = (summary.db[step] ??= { samples: 0 })
  g.samples++
  for (const [key, x] of Object.entries({ active, locks, tx, clients, bytes }))
    g[key] = Math.max(g[key] || 0, x)
}
let lastEvents = 0,
  lastSample = 0
for (const row of read('rt.csv')) {
  const [ms, kind, target, sockets, joins, fail, events] = row.split(',')
  const step = stress
    ? levels[
        Math.min(
          levels.length - 1,
          Math.max(0, Math.floor((Number(ms) - start) / 60000)),
        )
      ]
    : targetVus
  const g = (summary.rt[step] ??= {})
  if (kind === 'fail') g.first ??= row
  if (kind !== 'sample') continue
  if (lastSample && ms > lastSample)
    g.peakCallbacksPerSecond = Math.max(
      g.peakCallbacksPerSecond || 0,
      Math.round(((events - lastEvents) * 1000) / (ms - lastSample)),
    )
  lastEvents = Number(events)
  lastSample = Number(ms)
  for (const [key, x] of Object.entries({
    target,
    sockets,
    joins,
    fail,
    events,
  }))
    g[key] = Math.max(g[key] || 0, Number(x))
}
console.log(JSON.stringify(summary, null, 2))
