// Usage: node compare.cjs beforeDefault beforeStress afterDefault afterStress
const fs = require('node:fs')
const { execFileSync } = require('node:child_process')
const { createHash } = require('node:crypto')
const inputs = process.argv.slice(2)
if (inputs.length !== 4) throw Error('Expected four result directories')
const rows = [
  [
    'run',
    'step',
    'scope',
    'requests',
    'p50_ms',
    'p95_ms',
    'p99_ms',
    'errors',
    'error_pct',
    'rule_denials',
    'attempts_per_s',
    'successful_per_s',
    'first_failure_second',
    'first_failure_vus',
    'first_failure_endpoint',
    'first_failure_code',
  ],
]
const limits = [
  [
    'run',
    'step',
    'db_samples',
    'peak_db_clients',
    'active',
    'waiting',
    'longest_tx_s',
    'database_bytes',
    'connected',
    'join_callbacks_cumulative',
    'failure_callbacks_cumulative',
    'peak_observed_callbacks_per_s',
    'first_rt_failure',
  ],
]
const reasons = [['run', 'step', 'scenario', 'endpoint', 'reason', 'count']]
const manifest = []
for (const [i, dir] of inputs.entries()) {
  const run = [
    'before-default',
    'before-stress',
    'after-default',
    'after-stress',
  ][i]
  const r = JSON.parse(
    execFileSync(process.execPath, ['summarize.cjs', dir], {
      encoding: 'utf8',
    }),
  )
  const hashes = {}
  for (const name of ['start', 'summary', 'requests.log', 'rt.csv', 'db.csv'])
    hashes[name] = createHash('sha256')
      .update(fs.readFileSync(dir + '/' + name))
      .digest('hex')
  manifest.push({
    run,
    startUtc: new Date(r.start).toISOString(),
    sha256: hashes,
    network: fs
      .readFileSync(dir + '/summary', 'utf8')
      .split(/\r?\n/)
      .filter((x) => /data_(received|sent)/.test(x))
      .map((x) => x.trim()),
  })
  for (const [step, groups] of Object.entries({
    ...r.steps,
    endpoint: r.endpoints,
  })) {
    for (const [scope, g] of Object.entries(groups)) {
      rows.push([
        run,
        step,
        scope,
        g.n,
        ...g.p,
        g.fail,
        g.errorPct,
        g.denied,
        g.rps,
        g.successRps,
        g.first?.second,
        g.first?.vus,
        g.first?.name,
        g.first?.code,
      ])
    }
  }
  for (const [step, g] of Object.entries(r.db)) {
    const rt = r.rt[step] || {}
    limits.push([
      run,
      step,
      g.samples,
      g.clients,
      g.active,
      g.locks,
      g.tx,
      g.bytes,
      rt.sockets,
      rt.joins,
      rt.fail,
      rt.peakCallbacksPerSecond,
      rt.first,
    ])
  }
  for (const [label, count] of Object.entries(r.errors)) {
    const [step, flow, name, ...code] = label.split(' ')
    reasons.push([run, step, flow, name, code.join(' '), count])
  }
}
fs.mkdirSync('evidence', { recursive: true })
for (const [file, data] of Object.entries({
  requests: rows,
  limits,
  reasons,
})) {
  const csv = data
    .map((row) =>
      row
        .map((v) => (String(v ?? '').includes(',') ? JSON.stringify(v) : v))
        .join(','),
    )
    .join('\n')
  fs.writeFileSync('evidence/' + file + '.csv', csv + '\n')
}
fs.writeFileSync(
  'evidence/manifest.json',
  JSON.stringify(manifest, null, 2) + '\n',
)
