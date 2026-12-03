#!/usr/bin/env bash
# Firebird 6 (master snapshot) server for phoenix-bench.
# Usage: scripts/fb6.sh setup|start|stop|status
set -euo pipefail

FB_ROOT="${FB_ROOT:-$HOME/.local/firebird6/server}"
BENCH="$(cd "$(dirname "$0")/.." && pwd)"
DATA="$BENCH/data/fb"
PORT=3056
PIDFILE="$DATA/firebird.pid"
export FIREBIRD="$FB_ROOT"

case "${1:-}" in
  setup)
    mkdir -p "$DATA"
    if ! grep -q '^# phoenix-bench' "$FB_ROOT/firebird.conf"; then
      cat >> "$FB_ROOT/firebird.conf" <<EOF

# phoenix-bench
RemoteServicePort = $PORT
WireCrypt = Disabled
ServerMode = Super
# 16384 pages x 8 KB = 128 MB, same as Postgres shared_buffers
DefaultDbCachePages = 16384
EOF
    fi
    # Local test credentials for the benchmark only.
    printf "create or alter user SYSDBA password 'masterkey';\ncommit;\nquit;\n" \
      | "$FB_ROOT/bin/isql" -q -user sysdba "$FB_ROOT/security6.fdb"
    echo "configured $FB_ROOT for port $PORT"
    ;;
  start)
    mkdir -p "$DATA"
    if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
      echo "already running pid $(cat "$PIDFILE")"; exit 0
    fi
    nohup "$FB_ROOT/bin/firebird" > "$DATA/firebird.out" 2>&1 &
    echo $! > "$PIDFILE"
    for _ in $(seq 1 30); do
      if lsof -nP -iTCP:$PORT -sTCP:LISTEN >/dev/null 2>&1; then
        echo "firebird pid $(cat "$PIDFILE") listening on $PORT"; exit 0
      fi
      sleep 0.2
    done
    echo "firebird did not start; see $DATA/firebird.out" >&2; exit 1
    ;;
  stop)
    if [[ -f "$PIDFILE" ]]; then kill "$(cat "$PIDFILE")" 2>/dev/null || true; rm -f "$PIDFILE"; fi
    echo stopped
    ;;
  status)
    if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
      echo "running pid $(cat "$PIDFILE")"
    else
      echo "not running"; exit 1
    fi
    ;;
  *) echo "usage: $0 setup|start|stop|status" >&2; exit 2 ;;
esac
