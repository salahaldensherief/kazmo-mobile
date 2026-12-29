# Source checks at Mobile 33dabf3e and Dashboard 755614e2

## Mobile

Paths below are relative to lib/features unless otherwise specified.

| Check | Finding and evidence |
|---|---|
| M1 | main/presentation/main_screen.dart:73–80 calls initializeUnreadAndRealtime after the first frame. notifications/data/datasources/remote/notifications_remote_data_source.dart:103–116 listens for inserts filtered by user ID. |
| M2 | splash/presentation/splash_screen.dart:87–91 starts checkAndListen. app_status/data/datasources/remote/app_status_remote_data_source.dart:49 streams the table without a row filter. Actual delivery requires publication and row visibility. |
| M3 | active_session/presentation/active_session_cubit.dart:92–100 starts the user watcher. active_session/data/datasources/remote/active_session_watcher.dart:25–34,84–98 ties the user-filtered bookings channel to that subscription. |
| M4 | active_session_watcher.dart:111–146 adds one channel with two filters for booking and canteen events while a booking exists. |
| M5 | active_session_cubit.dart:103–114,275 starts the additional subscription on load, not strictly screen entry. active_session_stream.dart:4–16 guards repeated subscriptions. active_session_remote_data_source.dart:254–296 subscribes to the same two tables. Counted mobile scope is 3 idle and up to 5 active, excluding optional screens. |
| M6 | active_session_watcher.dart:102–114 coalesces queued refreshes before a full fetch. active_session_remote_data_source.dart:95–110,238–246,254–284 fetches session details again on the second path. No claim of exactly one query per event. |
| M7 | lib/core/mixins/realtime_watcher_mixin.dart:23,42 schedules a fixed timer. active_session_stream.dart:54 uses 3 seconds, active_session_cubit.dart:121 uses 5 seconds. A reconnect storm was not inferred from timer values. |
| M8 | active_session_cubit.dart:390–402 checks the active open-time booking every 30 seconds. The load fixture uses fixed sessions. |
| M9 | tournaments/data/datasources/remote/tournaments_remote_data_source.dart:507–515 maps streamed lists. tournament_match_roster.dart:12–18 only asks for names when players exist. This does not establish a full server query per event. |
| M10 | supabase/baseline/00000000000000_baseline_schema.sql:33074–33086 defines two permissive policies. Local pg_policies showed identical qual hashes 5d74b6e68ea0683bb8c57dee7a3a0ce6. Each expression contains is_super_admin and five permission predicates. The actual calls per event were not measured. |
| M11 | supabase/migrations/20261224140000_minimum_booking_lead_time_60_minutes.sql:94–111,245–250 sorts advisory locks and releases earlier holds by the same actor. Baseline:27652 excludes overlapping capacity periods. 20261228091000_cash_trust.sql:226–232 locks the hold at checkout. Baseline:26213–26216 also rejects lounge writer contention. |
| M12 | home/presentation/home_cubit.dart:93–99 starts five supporting loads and a conditional page fetch. Cache and location can change the network count. 20261222112513_qualify_discovery_geography_operator.sql:143–156 calls two helpers. 20261102211000_activity_discovery_selection_context.sql:39–67,82–89 implements the price helper via the same room context. |

## Dashboard

Paths below are relative to Dashboard lib.

| Check | Finding and evidence |
|---|---|
| D1 | core/streams/refreshing_stream.dart:6–7,40–50 uses a 300 ms debounce and a 30 s poll. features/reviews/data/datasources/reviews_remote_data_source.dart:114–116 overrides it to 10 s. The original poll could be postponed by new events. |
| D2 | features/requests/data/datasources/requests_realtime_invalidations.dart:25–73 defines five bindings on one channel. service_calls and booking_items have no row filter. An invalidation schedules a refresh subject to coalescing, not necessarily a query for each write. |
| D3 | features/shifts/presentation/shift_management/shift_realtime_subscription_manager.dart:21–56 combines shifts, shift_payments and shift_expenses. |
| D4 | features/system/presentation/cubit/app_status_cubit.dart:55–68 combines a channel with a 60 s timer. |
| D5 | features/bookings/data/datasources/booking_realtime_datasource.dart:27–28 only filters when scopedId is present. features/analytics/data/datasources/active_sessions_stream_helper.dart:19–33 supplies the live tab. S5 models 4 channels for status, live bookings, requests and shifts. Other screens change the total. |

HTTP payload sources include Mobile home/data/models/home_params.dart:30–42, home_remote_data_source_impl.dart:30–32,83–87,103–104,124,155, booking_remote_data_source.dart:135–208,276–278, checkout_payload_builder.dart:30–38, active_session_remote_data_source.dart:95–100,373–378,406–411 and Dashboard active_sessions_stream_helper.dart:33, requests_remote_data_source_impl.dart:55–61 and shift_remote_data_source_impl.dart:163.
