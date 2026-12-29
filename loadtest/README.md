# KAZMO isolated capacity test

Run from Mobile's `loadtest` directory in PowerShell. The simulator is outside Flutter assets.
Use Node 24, k6 1.3.0 on PATH (or set `$env:K6` to its executable), and the dedicated
PlaySpotAcceptance20261030 WSL Docker installation described in [the local guide](../tooling/local-supabase/README.md).
No Supabase CLI link, hosted SQL, cloud k6 output or real payment provider is needed.
The scripts intentionally refuse arbitrary targets and existing volumes.

## Prepare each copy

```powershell
npm ci --ignore-scripts
npm test
wsl -d PlaySpotAcceptance20261030 -u root -- bash ./bootstrap.sh before
Copy-Item .env.loadtest.before .env.loadtest
$env:USERS=200
node seed/run.cjs
node seed/run.cjs
node -e 'const {sql,id}=require("./local.cjs"); console.log(sql("set loadtest.fixture=$$"+id+"$$;"+require("fs").readFileSync("check-holds.sql","utf8")))'
```

The bootstrap uses pinned local CLI 2.122.0 with Postgres 17.11.0.006 and an internal Docker network.
It starts Auth, Kong, PostgREST, Realtime, Postgres and local mail. It sets the dev marker and disables
scheduled jobs. It uses the [December baseline](../supabase/baseline/README.md) **instead of** replaying
early history over it. The allowlist installs missing objects and later patches with normalized line endings.
The two legacy discovery patches target an obsolete signature. The script takes their helper definitions
and the complete December replacement. It extracts the standalone no-deposit function and grants needed
for the projection patch. This is a local test fixture, never a release migration list.

Only the synthetic auth admin runner needs the service key. Synthetic users are looked up by test email
and server-owned fixture marker. App rows have fixed UUIDs. `USERS` accepts 1–200 for seeding.
The measured profile needs 200 players plus five cashiers. Never print or commit the env files or private logs.

## Run once per profile

```powershell
$env:VUS=150
$env:MODE='default'
$env:RACE_HOUR=14
node realtime.js
$env:VUS=1000
$env:MODE='stress'
$env:RACE_HOUR=15
node realtime.js
```

The runner starts k6, a one-use loopback login broker and the SQL sampler. k6 setup requests
205 real password sessions from the broker. Each Realtime client uses a player or cashier JWT.
For a different peak change only VUS. With VUS unset the defaults are 150 for default and 1000 for stress.
Default runs for 5 + 10 + 2 minutes. Stress uses 10 s ramp and 50 s hold per level.
S3 adds 40 synchronized users for one iteration at minute six or second 35 respectively.
Use an unused RACE_HOUR (10–21) for each additional run in the same database.
`MODE=smoke` is a 14 s connectivity check. The workload mutates synthetic state.
A rerun against already booked rooms is not a fresh capacity comparison.

## Fixed copy

```powershell
wsl -d PlaySpotAcceptance20261030 -u root -- bash ./bootstrap.sh after
Copy-Item .env.loadtest.after .env.loadtest
node seed/run.cjs
node seed/run.cjs
node -e 'const {id,sql}=require("./local.cjs"); if(!id.endsWith("-b"))throw Error("wrong target");sql(require("fs").readFileSync("../supabase/migrations/20261229190000_reuse_lounge_discovery_context.sql","utf8").replaceAll("\r",""))'
```

Run the same commands above. The B project selects the bounded hold retry in k6.
Use `node summarize.cjs results/<run>` to see nearest-rank HTTP percentiles, error counts,
refusals, first failures, DB peaks and Realtime callbacks. Run
`node compare.cjs <before-default> <before-stress> <after-default> <after-stress>` with the four
result directories to regenerate the sanitized CSVs. Raw logs are ignored. The k6 network summary
includes setup. It excludes Node WebSocket traffic. Read [measurement caveats](REPORT.md)
before interpreting throughput or capacity.

## Isolation and shutdown

Ports 58321/58322 and 58331/58332 are loopback API/DB endpoints. The broker uses 58329.
Never reuse a linked project. Stop the load process before stopping services. For each created
stack run the following in the dedicated WSL guest, substituting the exact second ID for B.
This preserves volumes and credentials for recovery. Do not use reset or prune.

```bash
id=kazmo-loadtest-20261229
case "$id" in tgpdexoitemmpruepgyt|tmqhncduzlavgqoyjcmn) exit 9;; kazmo-loadtest-20261229|kazmo-loadtest-20261229-b) ;; *) exit 9;; esac
export DOCKER_HOST=unix:///run/playspot-docker.sock
cd "/opt/$id" && /opt/playspot-tools/supabase stop --project-id "$id"
```


## Additional checks

- After each profile, keep its RACE_HOUR and run `node verify.cjs`. It expects a complete 200-player seed, one race winner, zero overlapping live periods and player-scoped reads.
- The paired runs deliberately exercised refusals by submitting the cash request after a successful quote even for repeat actors. Set `$env:CLIENT_GUARDS='1'` to honor the quote's cash flags, use the standard 10-minute hold and keep one booker per VU until the 140-account booking pool is exhausted. The paired numbers use 5-minute holds and rotating accounts.
- To isolate WebSocket capacity on B, set `$env:MODE='sockets'` and `$env:VUS=1000`, then run `node realtime.js`. The probe opens one client every 50 ms and observes the final connections for 15 s. It performs no checkout or k6 HTTP loop. The optional commands below test only B's disposable generated Kong process. They change no hosted settings. Keep both socket probe results separate from the mixed workload.

```powershell
wsl -d PlaySpotAcceptance20261030 -u root -- bash ./gateway.sh expand
if ($LASTEXITCODE -ne 0) { throw 'Gateway configuration was not applied' }
try { node realtime.js } finally {
  wsl -d PlaySpotAcceptance20261030 -u root -- bash ./gateway.sh restore
}
```
