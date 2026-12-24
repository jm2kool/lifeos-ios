#!/bin/sh
# Runs the migration twice on a throwaway Postgres and checks how it behaves. Needs PostgreSQL 14 or later installed.
set -e
here=$(cd "$(dirname "$0")" && pwd)
bin=$(ls -d /usr/lib/postgresql/*/bin /opt/homebrew/opt/postgresql*/bin 2>/dev/null | sort -V | tail -1)
tmp=$(mktemp -d); chmod 777 "$tmp"
as() { if [ "$(id -u)" = 0 ]; then su postgres -s /bin/sh -c "$1"; else sh -c "$1"; fi; }
trap 'as "$bin/pg_ctl -D $tmp/db -m immediate stop" >/dev/null 2>&1; rm -rf "$tmp"' EXIT
as "$bin/initdb -D $tmp/db -U postgres" >/dev/null
as "$bin/pg_ctl -D $tmp/db -o '-k $tmp -c listen_addresses=' -w -l $tmp/log start" >/dev/null
run() { psql -h "$tmp" -U postgres -d postgres -q -v ON_ERROR_STOP=1 "$@"; }
run -f "$here/stubs.sql"
run -f "$here/../migrations/0001_fathom.sql" 2>&1 | grep -v NOTICE || true
run -f "$here/../migrations/0001_fathom.sql" 2>&1 | grep -v NOTICE || true
run -At -f "$here/behaviour.sql" 2>&1 | sed -E 's/^psql:[^ ]+ NOTICE:  //' | grep -v '^$'
