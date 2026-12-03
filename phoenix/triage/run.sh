#!/usr/bin/env bash
# Run a reproduction script against a fresh database on the Firebird 6 snapshot server.
# Usage: phoenix/triage/run.sh phoenix/triage/repro/<issue>.sql [--keep]
# Output is written next to the script as <issue>.out and echoed.
set -euo pipefail

FB_ROOT="${FB_ROOT:-$HOME/.local/firebird6/server}"
export FIREBIRD="$FB_ROOT"
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$HERE/work"
SQL="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
NAME="$(basename "$SQL" .sql)"
DB="$WORK/$NAME.fdb"
OUT="${SQL%.sql}.out"
ISQL=("$FB_ROOT/bin/isql" -q -user SYSDBA -password masterkey)

mkdir -p "$WORK"
rm -f "$DB"
printf "create database 'localhost/3056:%s' page_size 8192 default character set utf8;\nquit;\n" "$DB" | "${ISQL[@]}"

{
  echo "-- isql: $("${ISQL[@]}" -z localhost/3056:"$DB" </dev/null 2>/dev/null | head -1 | sed 's/^ISQL Version: //')"
  echo "-- engine: $(printf "set list on;\nselect rdb\$get_context('SYSTEM','ENGINE_VERSION') v from rdb\$database;\n" | "${ISQL[@]}" localhost/3056:"$DB" | awk '/^V /{print $2}'), SuperServer, $(uname -sm)"
  "${ISQL[@]}" -e -m localhost/3056:"$DB" -i "$SQL" 2>&1 || true
} | tee "$OUT"

[[ "${2:-}" == "--keep" ]] || rm -f "$DB"
