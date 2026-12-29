const { env, guard, id, verifyLocalDatabase } = require('./local.cjs')
const { createClient } = require('@supabase/supabase-js')
const fs = require('fs'),
  http = require('http'),
  { spawn } = require('child_process'),
  { randomUUID } = require('crypto')
const mode = process.env.MODE || 'default',
  n = Number(process.env.VUS || (mode === 'stress' ? 1000 : 150))
if (
  !Number.isInteger(n) ||
  n < 1 ||
  n > 1000 ||
  !['default', 'stress', 'smoke', 'sockets'].includes(mode)
)
  throw Error('profile')
const hour = Number(process.env.RACE_HOUR || 12)
if (!Number.isInteger(hour) || hour < 10 || hour > 21) throw Error('hour')
verifyLocalDatabase()
const dir = 'results/' + Date.now() + '-' + mode
fs.mkdirSync(dir, { recursive: true })
fs.writeFileSync(
  dir + '/run.json',
  JSON.stringify({
    id,
    n,
    mode,
    hour,
    clientGuards: process.env.CLIENT_GUARDS === '1',
  }),
)
const log = (...x) =>
  fs.appendFileSync(dir + '/rt.csv', [Date.now(), ...x].join(',') + '\n')
const key = (i) => '00000000-0000-4000-8000-' + String(i).padStart(12, '0')
const client = () =>
  createClient(env.API_URL, env.ANON_KEY, {
    auth: {
      autoRefreshToken: false,
      persistSession: false,
      detectSessionInUrl: false,
    },
  })
async function login(i) {
  guard()
  const { data, error } = await client().auth.signInWithPassword({
    email: 'vu' + i + '@kazmo-loadtest.test',
    password: env.PASSWORD,
  })
  if (error) throw Error('auth ' + i + ' ' + error.status + ' ' + error.code)
  return { token: data.session.access_token, id: data.user.id }
}
let clients = [],
  connected = 0,
  joined = 0,
  failed = 0,
  events = 0
async function open(i, users) {
  const k = i % 20,
    a = (Math.floor(i / 20) * 2 + k - 1) % 20,
    staff = Math.floor(i / 20) % 5
  const user = users[k === 0 ? staff : k <= 2 ? 5 + a : 25 + (i % 140)]
  const c = client()
  clients.push(c)
  await c.realtime.setAuth(user.token)

  const lounge = 'lounge_id=eq.' + key(staff + 1),
    booking = key(1100 + a)
  function channel(topic, ...tables) {
    const ch = c.channel(topic)
    for (const [table, filter] of tables)
      ch.on(
        'postgres_changes',
        {
          event: table === 'notifications' ? 'INSERT' : '*',
          schema: 'public',
          table,
          ...(filter ? { filter } : {}),
        },
        () => events++,
      )
    ch.subscribe((status, error) => {
      if (status === 'SUBSCRIBED') joined++
      else if (status !== 'CLOSED') {
        failed++
        const reason = String(error?.message || status)
          .replace(/[\w.-]{32,}/g, '[redacted]')
          .replace(/[\r\n,]/g, ' ')
          .slice(0, 180)
        log(
          'fail',
          i + 1,
          topic.split(':')[0],
          status,
          reason,
          connected,
          joined,
        )
      }
    })
  }
  channel('app_status', ['app_status'])
  if (k === 0) {
    channel('bookings', ['bookings', lounge])
    channel(
      'requests',
      ['service_calls'],
      ['canteen_orders', lounge],
      ['client_requests', lounge],
      ['booking_items'],
      ['bookings', lounge],
    )
    channel(
      'shifts',
      ['shifts', lounge],
      ['shift_payments'],
      ['shift_expenses'],
    )
  } else {
    channel('notifications', ['notifications', 'user_id=eq.' + user.id])
    channel('user_sessions', ['bookings', 'user_id=eq.' + user.id])
    if (k <= 2)
      for (const t of ['session', 'booking'])
        channel(
          t,
          ['bookings', 'id=eq.' + booking],
          ['canteen_orders', 'booking_id=eq.' + booking],
        )
  }
}
async function loginPool() {
  const users = []
  for (let i = 0; i < 205; i += 5)
    users.push(
      ...(await Promise.all(Array.from({ length: 5 }, (_, j) => login(i + j)))),
    )
  return users
}
// Keep this diagnostic separate from mixed throughput. No checkout or polling.
async function socketProbe() {
  const users = await loginPool()
  const pause = (ms) => new Promise((resolve) => setTimeout(resolve, ms))
  const start = Date.now()
  fs.writeFileSync(dir + '/start', String(start))
  let peak = 0
  const sample = () => {
    connected = clients.filter((c) => c.realtime.isConnected()).length
    peak = Math.max(peak, connected)
    log('sample', clients.length, connected, joined, failed, events)
  }
  for (let i = 0; i < n; i++) {
    await open(i, users)
    await pause(50)
    if (i % 20 === 19) sample()
  }
  for (let elapsed = 0; elapsed < 15; elapsed++) {
    await pause(1000)
    sample()
  }
  console.log(dir, { peak, connected, joined, failed, events })
  process.exit(0)
}
const run = randomUUID()
const server = http.createServer(async (req, res) => {
  if (req.url !== '/' + run || req.method !== 'GET') {
    res.writeHead(403).end()
    return
  }
  try {
    const users = await loginPool()
    res.end(JSON.stringify(users))
    server.close()
    const start = Date.now()
    console.log(dir, 'authenticated', users.length)
    fs.writeFileSync(dir + '/start', String(start))
    const levels = [25, 50, 100, 200, 400, 800, 1000].filter((x) => x <= n)
    if (!levels.includes(n)) levels.push(n)
    setInterval(() => {
      const t = (Date.now() - start) / 1000,
        s = Math.min(Math.floor(t / 60), levels.length - 1),
        prev = levels[s - 1] || 0
      const target = Math.round(
        mode === 'stress'
          ? prev + (levels[s] - prev) * Math.min(1, (t - s * 60) / 10)
          : mode === 'smoke'
            ? n
            : n * Math.min(1, t / 300, Math.max(0, (1020 - t) / 120)),
      )
      while (clients.length < target)
        open(clients.length, users).catch((e) => {
          log('exception', e.name)
          console.error(e.name)
        })
      while (clients.length > target) clients.pop().removeAllChannels()
      connected = clients.filter((c) => c.realtime.isConnected()).length
      log('sample', target, connected, joined, failed, events)
    }, 1000)
  } catch (e) {
    console.error(e.message)
    res.writeHead(503).end()
  }
})
if (mode === 'sockets')
  socketProbe().catch((e) => {
    console.error(e.name)
    process.exit(1)
  })
else
  server.listen(58329, '127.0.0.1', () => {
    guard()
    const child = spawn(
      process.env.K6 || 'k6',
      [
        'run',
        '--quiet',
        '--no-usage-report',
        '--log-format',
        'raw',
        '--console-output',
        dir + '/requests.log',
        'workload.js',
      ],
      {
        env: {
          ...process.env,
          VUS: String(n),
          MODE: mode,
          REF: id,
          FIXED: id.endsWith('-b') ? '1' : '0',
          ANON: env.ANON_KEY,
          RUN: run,
          RACE_HOUR: String(hour),
        },
        stdio: ['ignore', fs.openSync(dir + '/summary', 'w'), 'pipe'],
      },
    )
    // Per-request errors are already counted by workload.js. Never print raw auth output.
    child.stderr.on('data', () => {})
    child.on('error', () => {
      console.error('Could not start k6')
      process.exit(1)
    })
    child.on('exit', (code) => {
      console.log(dir, code, { joined, connected, failed, events })
      process.exit(code ?? 1)
    })
  })

const sampler = spawn(
  'wsl.exe',
  [
    '-d',
    'PlaySpotAcceptance20261030',
    '-u',
    'root',
    '--',
    'docker',
    '-H',
    'unix:///run/playspot-docker.sock',
    'exec',
    '-i',
    '-e',
    'PGAPPNAME=loadtest-' + run,
    'supabase_db_' + id,
    'psql',
    '-XqAt',
    '-F',
    ',',
    '-U',
    'supabase_admin',
    '-d',
    'postgres',
  ],
  { stdio: ['pipe', 'pipe', 'inherit'] },
)
sampler.stdin.end(
  fs
    .readFileSync('sample.sql', 'utf8')
    .replace(
      '\\watch 2',
      '\\watch 2 count=' +
        (mode === 'stress' ? 330 : mode === 'smoke' ? 135 : 630),
    ),
)
sampler.stdout.on('data', (b) => fs.appendFileSync(dir + '/db.csv', b))
process.on('exit', () => {
  guard()
  const { spawnSync } = require('child_process')
  spawnSync(
    'wsl.exe',
    [
      '-d',
      'PlaySpotAcceptance20261030',
      '-u',
      'root',
      '--',
      'docker',
      '-H',
      'unix:///run/playspot-docker.sock',
      'exec',
      '-i',
      'supabase_db_' + id,
      'psql',
      '-XqAt',
      '-U',
      'supabase_admin',
      '-d',
      'postgres',
    ],
    {
      input:
        "select pg_terminate_backend(pid) from pg_stat_activity where application_name='loadtest-" +
        run +
        "' and state='idle';",
      timeout: 5000,
    },
  )
  sampler.kill()
})
