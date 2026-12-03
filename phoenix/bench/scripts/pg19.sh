#!/usr/bin/env bash
# Postgres 19 server for phoenix-bench (separate from the Postgres 16 on 5432).
# Usage: scripts/pg19.sh setup|start|stop|status|sync|async
set -euo pipefail

PG_BIN="${PG_BIN:-/opt/homebrew/opt/postgresql@19/bin}"
BENCH="$(cd "$(dirname "$0")/.." && pwd)"
DATA="$BENCH/data/pg"
PORT=5419
PSQL=("$PG_BIN/psql" -h 127.0.0.1 -p $PORT -U bench -d postgres -qAt)
# macOS: without a valid LC_ALL the postmaster aborts ("became multithreaded during startup").
export LC_ALL="${LC_ALL:-en_US.UTF-8}"

case "${1:-}" in
  setup)
    if [[ ! -f "$DATA/PG_VERSION" ]]; then
      "$PG_BIN/initdb" -D "$DATA" -U bench --auth=trust -E UTF8 --locale=C >/dev/null
    fi
    if ! grep -q '^# phoenix-bench' "$DATA/postgresql.conf"; then
      cat >> "$DATA/postgresql.conf" <<EOF

# phoenix-bench
port = $PORT
listen_addresses = '127.0.0.1'
unix_socket_directories = '$DATA'
shared_buffers = 128MB
max_connections = 200
EOF
    fi
    mkdir -p "$BENCH/data/pgts"
    echo "initialised $DATA for port $PORT"
    ;;
  start)
    "$PG_BIN/pg_ctl" -D "$DATA" -l "$BENCH/data/pg.log" -w start >/dev/null
    echo "postgres listening on $PORT"
    ;;
  stop)
    "$PG_BIN/pg_ctl" -D "$DATA" -m fast -w stop >/dev/null || true
    echo stopped
    ;;
  status)
    "$PG_BIN/pg_ctl" -D "$DATA" status
    ;;
  sync)
    # Durable: defaults (fsync on, synchronous_commit on, full_page_writes on).
    "${PSQL[@]}" -c "ALTER SYSTEM RESET fsync" -c "ALTER SYSTEM RESET synchronous_commit" \
      -c "ALTER SYSTEM RESET full_page_writes" -c "SELECT pg_reload_conf()" >/dev/null
    echo "postgres durable"
    ;;
  async)
    # Unsynced: no flushing at all, the analogue of Firebird ForcedWrites OFF.
    "${PSQL[@]}" -c "ALTER SYSTEM SET fsync = off" -c "ALTER SYSTEM SET synchronous_commit = off" \
      -c "ALTER SYSTEM SET full_page_writes = off" -c "SELECT pg_reload_conf()" >/dev/null
    echo "postgres unsynced"
    ;;
  *) echo "usage: $0 setup|start|stop|status|sync|async" >&2; exit 2 ;;
esac
