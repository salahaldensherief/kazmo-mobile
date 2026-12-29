#!/usr/bin/env bash
# Optional diagnostic for the generated Kong container, never a hosted setting.
set -euo pipefail
id=kazmo-loadtest-20261229-b
export DOCKER_HOST=unix:///run/playspot-docker.sock
case "$id" in tgpdexoitemmpruepgyt|tmqhncduzlavgqoyjcmn) exit 9 ;; esac
test "$(docker info --format '{{.ID}}')" = a5425fa1-5622-4997-8e86-a80a06cec53d
test "$(docker network inspect "$id-internal" --format '{{.Internal}}')" = true
name=supabase_kong_$id
test "$(docker inspect "$name" --format '{{range $k,$v := .NetworkSettings.Networks}}{{$k}}{{end}}')" = "$id-internal"
case "${1:-}" in expand|restore) ;; *) exit 2 ;; esac
docker exec -i "$name" sh -s "$1" <<'CONFIG'
set -eu
cd /usr/local/kong
# Save a copy only in this disposable container, and require a clean preimage.
if [ "$1" = expand ]; then
  ! grep -q 'worker_connections' nginx.conf || exit 1
  if [ -f nginx.conf.loadtest-original ]; then
    cmp nginx.conf nginx.conf.loadtest-original
  else
    cp nginx.conf nginx.conf.loadtest-original
  fi
  sed '/^events {$/a\    worker_connections 4096;' nginx.conf.loadtest-original >nginx.conf.loadtest
  grep -q 'worker_connections 4096' nginx.conf.loadtest
  nginx -p /usr/local/kong -t -c nginx.conf.loadtest
  cp nginx.conf.loadtest nginx.conf
else
  cmp nginx.conf nginx.conf.loadtest
  cp nginx.conf.loadtest-original nginx.conf
fi
nginx -p /usr/local/kong -c nginx.conf -s reload
CONFIG
