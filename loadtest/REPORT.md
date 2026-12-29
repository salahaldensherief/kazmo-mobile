# KAZMO capacity results · 29–30 December 2026

**3 mobile channels idle, up to 5 with a loaded session, 4 in the modeled cashier tab.**
These are subscriptions on a shared socket per simulated client. See [M1–M12 and D1–D5](SOURCE.md).

## Where it broke first

The first operational failure in the original ramp was at **30 active VUs, second 61**.
The hold RPC returned HTTP 500, CASHIER_WRITER_BUSY_RETRY. The lounge-wide nonblocking
lock in [guard_cashier_online_hold](../supabase/baseline/00000000000000_baseline_schema.sql#L26214)
raises SQLSTATE 55P03 even when different rooms share a lounge. The stepped run first
reproduced it at 124 VUs. These are observations, not deterministic concurrency ceilings.
The first baseline Realtime transport failure was client 162 with 158 open sockets.
After the changes the stepped run opened 200 sockets and failed on client 201.
**Do not release on the strength of this test.** Both runs lost all measured
HTTP requests in the 800 and 1,000 steps.

## What changed

- Mobile 76f7d459 materializes one activity context per paged lounge in
  [the forward SQL migration](../supabase/migrations/20261229190000_reuse_lounge_discovery_context.sql).
  The former price helper called the same context again. Discovery p95 fell from 1,732.36
  to 163.93 ms, search from 1,738.57 to 157.93 ms. The [regression](../supabase/tests/discover_lounges.test.mjs#L172)
  compared entire JSON payloads, as did three local PostgreSQL queries. The migration
  checks the wrapper and previous CTE and retains the invoker and grants.
- [Mobile hold acquisition](../lib/features/booking/data/datasources/remote/booking_remote_data_source.dart#L142)
  now retries only the explicit 55P03 writer rejection once after 50–150 ms of jitter.
  Baseline had 18 hold collisions. All 17 retry requests in the second default run succeeded.
  Checkout, other errors and ambiguous transport failures are never replayed by this change.
- Dashboard [59a74252](https://github.com/salahaldensherief/kazmo-dashboard/pull/97)
  keeps the polling deadline while requests stay serialized. The [fake clock test](https://github.com/salahaldensherief/kazmo-dashboard/blob/59a74252/test/core/streams/refreshing_stream_test.dart#L9)
  sent 150 events at 200 ms intervals. The original delivered one value in 30 s and the fix delivered two.
  k6 exercises RPCs directly. No Dart performance gain can be attributed to this test.

## HTTP measurements

The [per-scenario and endpoint CSV](evidence/requests.csv) gives p50/p95/p99, first error,
attempted and successful requests/s, operational error percentage and separate business denials.
The [reason counts](evidence/reasons.csv), [sampler peaks](evidence/limits.csv) and
[raw file hashes and network totals](evidence/manifest.json) accompany it.
Each pair below is before → after. Latencies in ms include failed attempts.
Rates refer to requests, not completed customer journeys.

| Default 17 min | p50 | p95 | p99 | Errors / requests | Successful requests/s |
|---|---:|---:|---:|---:|---:|
| S1 Browse | 182.22 → 11.64 | 1339.21 → 127.48 | 2359.76 → 174.96 | 6/39512 → 1/47810 | 38.731 → 46.872 |
| S2 Book | 97.89 → 7.35 | 1384.97 → 19.72 | 2435.30 → 42.77 | 218/7316 → 27/8452 | 5.413 → 6.282 |
| S3 Race | 923.37 → 382.49 | 1997.32 → 1281.79 | 2478.02 → 1285.04 | 0/42 → 0/42 | 0.003 → 0.003 |
| S4 Session | 35.08 → 5.63 | 1256.94 → 22.45 | 2653.87 → 66.93 | 1/886 → 0/896 | 0.868 → 0.878 |
| S5 Cashier | 67.11 → 8.60 | 1087.97 → 22.10 | 2071.84 → 64.73 | 0/645 → 0/663 | 0.632 → 0.650 |
| All | 154.03 → 9.72 | 1345.47 → 123.12 | 2384.77 → 170.97 | 225/48401 → 28/57863 | 45.647 → 54.685 |

During the ten-minute plateau, S1 p95 was 1544.61 → 132.27 ms and S5 p95 was
1272.85 → 19.90 ms. The single 40-user race added load on top of the requested peak.
Both default races produced one confirmed database insert and 39 slot refusals.
[Post-run checks](verify.cjs) found one booking per tested race slot and zero overlapping
active capacity periods. A player could read their own fixture but not the second player's booking.

| Stress target | p95 ms | Operational errors | Maximum open sockets |
|---:|---:|---:|---:|
| 25 | 328.99 → 177.85 | 0% → 0% | 25 → 25 |
| 50 | 341.77 → 86.73 | 0% → 0% | 50 → 50 |
| 100 | 431.65 → 80.95 | 0% → 0% | 100 → 100 |
| 200 | 1832.87 → 93.89 | 80.4087% → 0.0345% | 195 → 200 |
| 400 | 21.49 → 71.76 | 100% → 82.2636% | 195 → 200 |
| 800 | 27.92 → 36.76 | 100% → 100% | 195 → 200 |
| 1000 | 30.64 → 88.48 | 100% → 100% | 195 → 200 |

At 1,000, 25,494 → 25,110 requests failed. Fast EOF responses make the p95 look small.
There were 633 → 650 successful channel callbacks and 2,714 → 2,600 failure callbacks
by the end of stress. Callbacks include retries. In the second default run client 147
had three join timeouts before recovering to 150 sockets and 490 joins.

## Limits and remaining capacity

The Supabase organization API returned Free. Reference values below use the published
[Realtime limits](https://supabase.com/docs/guides/realtime/limits),
[compute table](https://supabase.com/docs/guides/platform/compute-and-disk)
and [billing allowances](https://supabase.com/docs/guides/platform/billing-on-supabase).
The measured projects are local, with 12 WSL CPUs and 7,778 MiB guest memory shared
with other processes. Neither runs hosted Nano hardware. Supavisor was disabled,
so there was no local pool mode or pool size. Both local tenant records showed 200 concurrent
users, 100 events/s and 100 joins/s. PostgreSQL reported max_connections=100.
The second run's peaks are below. Reference differences are arithmetic, not hosted acceptance.

| Resource | Free reference | Default 150 peak and margin | 1000 step peak and margin |
|---|---|---|---|
| Realtime clients | 200 | 150, 50 spare | 200, zero spare, 800 unmet |
| Messages/s | 100 | 4 observed change callbacks/s | 0 callbacks/s during failure |
| DB clients | 60 on Nano | 31, 29 below reference | 31, 29 below reference |
| Pooler clients | 200 on Nano | Not measured | Not measured |
| Egress | 5 GB per billing period | 358 MB received by k6 over default | 75 MB over the whole stress run |
| Database size | 500 MB | 34.82 MB, 465.18 MB below | 35.79 MB, 464.21 MB below |

Actual message headroom and billable egress are unknown. Callback counts omit protocol
traffic, and the k6 transfer totals omit Node. At the failed steps very little traffic
reached Postgres. Database headroom cannot be extrapolated from rejected requests.
The 2-second samples found zero waiting locks at the default load. Try-lock
rejections do not wait. Longest observed transaction was 1.36 → 0.219 seconds.
pg_stat_statements was enabled. The sampler captured IDs, calls and cumulative execution
time for the five highest totals. No continuous CPU series was captured.

## Release gaps and scope

1. A clean attempt with CLI 2.122.0 reached file 4 of 172 and failed on
   [20260331000004:196](../supabase/migrations/20260331000004_validate_mobile_booking_price.sql#L196)
   with SQLSTATE 42P01, missing public.bookings. No historical file was edited.
   [bootstrap.sh](bootstrap.sh) reproduces the alternate isolated fixture, not a hosted upgrade.
2. Read-only hosted metadata showed 100 public/private tables, 178 policies and 23 published
   tables. Local had 106, 178 and 3. Only bookings, notifications and customer_refund_requests
   were published locally. Joining a channel did not guarantee event delivery.
   The hosted catalog lacked both activity discovery helpers and quote_booking_extension.
   Do not apply this migration there without reconciling prerequisites and revalidating the full chain.
3. The four paired runs used 205 Auth users, 12 lounges, 72 rooms, 20 active synthetic bookings,
   12 shifts and 5 cashiers. Staff were also fixture owners. This does not prove least privilege.
   The first copy had two smoke bursts and a checkout probe before measurement. The second started
   freshly seeded. Stress followed default on each copy. The initial sampler used k6 error codes
   before PostgREST codes, later runs preferred SQLSTATE. Notification subscriptions originally
   listened for all changes and were narrowed to inserts for the rerun.
4. The 1,616 → 2,056 default rule refusals include deliberate attempts beyond the active cash limit.
   [Client guards](../lib/features/checkout/presentation/checkout_cubit.dart#L532) would suppress
   unavailable cash submissions. [Same-actor test](check-holds.sql) reproduced immediate invalidation
   of an earlier hold. The expired-hold counts of 199 → 8 are sensitive to account reuse and timing.
   Remaining default failures included one checkout writer refusal, one timeout and one EOF.
   No rule, ledger, amount, RLS policy or payment transition was changed.
5. S5 uses one cashier per 20 simulated users, reusing the five staff identities. The k6 loops
   include 30-second session and cashier reads, not a full Flutter runtime. The WebSocket harness
   counts callbacks without issuing every UI refetch. Polling, policy cost, reconnect storms and
   filtering changes still need production-equivalent evidence. No plan or hardware purchase is
   justified by these local results alone. A 1,000-socket target exceeds Free by 800.
6. See [reproduction and shutdown](README.md). No merge, hosted database change or production
   deployment was performed. Dashboard [draft #97](https://github.com/salahaldensherief/kazmo-dashboard/pull/97)
   produced two Vercel Preview records for commit 59a74252 (kazmo-dashboard and dr-sakr-portfolio)
   and zero production records. Review the second connection before promotion.

## Isolating the connection ceiling

Both local Kong logs contained “512 worker_connections are not enough” during mixed load.
The first warning on A was 2026-12-29 18:17:42 UTC and on B it was 21:51:29 UTC.
Two additional B probes each attempted 1,000 authenticated sockets with no k6 request loop.
The original worker limit and the temporary 4,096 configuration both peaked at 200 open
sockets, 650 joined channels and 2,600 failed join callbacks. In the expanded probe the
Realtime log contained 619 “Too many connected users” messages in one 50 s sample.
Kong produced zero worker-limit warnings in the sampled 40 s. The original file was
restored and compared byte-for-byte. The WebSocket ceiling persisted independently of
the gateway warning. The cause of each HTTP failure cannot be assigned from these probes.
