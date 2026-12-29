SELECT (extract(epoch from clock_timestamp())*1000)::bigint,
count(*) filter(where state='active'),count(*) filter(where wait_event_type='Lock'),
coalesce(round(max(extract(epoch from clock_timestamp()-xact_start))::numeric,3),0),
count(*) filter(where backend_type='client backend'),
pg_database_size(current_database()),
(select string_agg(queryid||':'||calls||':'||round(total_exec_time::numeric),';')
from (select queryid,calls,total_exec_time from extensions.pg_stat_statements order by total_exec_time desc limit 5) t)
FROM pg_stat_activity;
\watch 2
