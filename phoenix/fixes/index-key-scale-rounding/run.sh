#!/bin/bash
# Run the sweep on one engine, embedded, into its own database:  run.sh <engine root> <output file>
set -euo pipefail
R=$(cd "$1" && pwd); OUT=$2; HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$HERE/gen.py" > "$W/sweep.sql"
{ echo "create database '$W/sweep.fdb';"; cat "$W/sweep.sql"; echo "quit;"; } > "$W/run.sql"
env -u FIREBIRD_BOOT_BUILD FIREBIRD="$R" ISC_USER=SYSDBA timeout 1800 "$R/bin/isql" -q -m -i "$W/run.sql" > "$OUT" 2>&1 < /dev/null || true
