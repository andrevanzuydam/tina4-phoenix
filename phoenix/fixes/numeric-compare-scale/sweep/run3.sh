#!/bin/bash
# Run review r6b's three-way join sweep (gen3.py) on one engine, embedded, into its own database:
#   run3.sh <engine root> <output file>
# Compare two outputs with: python3 gen3.py | sed '/^set explain on;/i\
# set echo on;' > sweep3.sql; python3 compare.py sweep3.sql master.out fix.out
set -euo pipefail
R=$(cd "$1" && pwd); OUT=$2; HERE=$(cd "$(dirname "$0")" && pwd)
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
python3 "$HERE/gen3.py" | sed '/^set explain on;/i\
set echo on;' > "$W/sweep3.sql"
{ echo "create database '$W/sweep3.fdb';"; cat "$W/sweep3.sql"; echo "quit;"; } > "$W/run.sql"
env -u FIREBIRD_BOOT_BUILD FIREBIRD="$R" ISC_USER=SYSDBA "$R/bin/isql" -q -m -i "$W/run.sql" > "$OUT" 2>&1 < /dev/null
