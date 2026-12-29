#!/usr/bin/env bash
# Run only in the isolated WSL distro. No linked project, API tokens or remote SQL.
set -euo pipefail
umask 077
src=$(cd "$(dirname "$0")/.." && pwd)
cd "$src/loadtest"
export DOCKER_HOST=unix:///run/playspot-docker.sock
unset SUPABASE_ACCESS_TOKEN SUPABASE_DB_PASSWORD SUPABASE_PROJECT_ID
cli=/opt/playspot-tools/supabase
case "${1:-}" in
  before) id=kazmo-loadtest-20261229; port=5832 ;;
  after) id=kazmo-loadtest-20261229-b; port=5833 ;;
  *) echo "Use before or after"; exit 2 ;;
esac
net=$id-internal
db=supabase_db_$id
guard(){
 case "$id" in
 tgpdexoitemmpruepgyt|tmqhncduzlavgqoyjcmn) exit 9 ;;
 kazmo-loadtest-20261229|kazmo-loadtest-20261229-b) ;;
 *) exit 9 ;;
 esac
 test "$DOCKER_HOST" = unix:///run/playspot-docker.sock
}
guard
test "$(docker info --format '{{.ID}}')" = a5425fa1-5622-4997-8e86-a80a06cec53d
test -z "$(docker ps -aq --filter name="$id")"
test -z "$(docker volume ls -q --filter name="$id")"
test ! -e ".env.loadtest.$1"
guard; mkdir "/opt/$id"
cd "/opt/$id"
guard; docker network create --internal -o com.docker.network.bridge.host_binding_ipv4=127.0.0.1 "$net"
guard; mkdir -p supabase/.temp
guard; echo 17.11.0.006 >supabase/.temp/postgres-version
guard; sed "s/playspot-dev-clean-internal-20261031/$net/g;s/playspot-dev-clean-20261031/$id/g;s/5682/$port/g" "$src/tooling/dev-stack/loopback_relay.py" >bridge.py
guard; sed "s/playspot-dev-clean-20261031/$id/g;s/5682/$port/g" "$src/tooling/dev-stack/config.toml" >supabase/config.toml
guard; nohup python3 bridge.py >bridge.log 2>&1 </dev/null &
guard; "$cli" start --network-id "$net" -x imgproxy,edge-runtime,logflare,vector,supavisor,studio,postgres-meta,storage-api >start.log 2>&1
guard; "$cli" status -o env 2>/dev/null | grep -E '^(API_URL|ANON_KEY|SERVICE_ROLE_KEY)=' >.env.loadtest
grep -Fxq "API_URL=\"http://127.0.0.1:${port}1\"" .env.loadtest
guard; printf 'PROJECT_REF=%s\nPASSWORD=%s\n' "$id" "$(cat /proc/sys/kernel/random/uuid)" >>.env.loadtest
sql(){
 guard
 test "$(docker network inspect "$net" --format '{{.Internal}}')" = true
 test "$(docker inspect "$db" --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}')" = "$net"
 docker exec -i "$db" psql -X -v ON_ERROR_STOP=1 -qAt -U "${role:-postgres}" -d postgres "$@"
}
# CRLF breaks migration patches that search for a literal LF before END.
apply(){
 for f in "$@"; do
 echo "${f##*/}"
 tr -d '\r' <"$f" | sql >/dev/null
 done
}
role=supabase_admin sql -c "ALTER DATABASE postgres SET playspot.local_dev_marker='1'" </dev/null
cd "$src/supabase/baseline"
apply default_privileges.sql 00000000000000_baseline_schema.sql post_restore.sql
role=supabase_admin apply grants.sql
cd ../migrations
# Restore the missing foundations. This is a disposable dev fixture only.
apply 20261011065428* 20261025[12]* 20261026* 20261027*
apply 202611011503* 202611011545* 202611011601*
# Only install the helper definitions. The old nine-argument discovery RPC
# patches are superseded by the complete December ten-argument replacement.
for f in 202611012318* 202611022110*; do
 grep -q '^DO \$patch\$' "$f"
 { sed '/^DO \$patch\$/,$d' "$f" | tr -d '\r'; echo 'COMMIT;'; } | sql
done
# Standalone verification function and grants needed by the projection patch.
# Do not replay the historical open-time rewrite against this baseline.
grep -q '^CREATE FUNCTION public.verify_booking_no_deposit_transfer' 202611021628*
sed -n '1,4p;/^CREATE FUNCTION public.verify_booking_no_deposit_transfer/,$p' 202611021628* | tr -d '\r' | sql
apply 202611021700* 202611121600* 202611301500*
apply 20261206* 202612071[2-3]* 202612071[56]* 20261215* 20261222* 20261223* 20261224* 20261225* 202612262100* 2026122809*
role=supabase_admin sql -c "UPDATE cron.job SET active=false; NOTIFY pgrst,'reload schema';" </dev/null
guard; cp "/opt/$id/.env.loadtest" "$src/loadtest/.env.loadtest.$1"
echo "$id ready"
