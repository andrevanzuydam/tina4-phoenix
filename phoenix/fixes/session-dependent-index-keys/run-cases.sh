#!/usr/bin/env bash
# Run cases.sql against a QA engine tree started with phoenix/qa/qa.sh and report which
# r* (expected refused) and k* (expected kept) definitions came out wrong.
#   run-cases.sh <engine root> [out file]
set -uo pipefail
E="${1:?engine root}"; OUT="${2:-/tmp/sidx-cases.out}"
PORT=$(sed -n 's/^RemoteServicePort = //p' "$E/firebird.conf")
DB=/tmp/sidx-cases-$PORT.fdb
HERE="$(cd "$(dirname "$0")" && pwd)"
unset FIREBIRD_BOOT_BUILD
rm -f "$DB"
{ echo "create database 'localhost/$PORT:$DB' user SYSDBA password 'masterkey'; set bail off;"; cat "$HERE/cases.sql"; } \
  | FIREBIRD="$E" "$E/bin/isql" -q -e -m > "$OUT" 2>&1
created=$(awk '/^CREATED/ {print $2}' "$OUT" | sort)
bad=0
for r in $(grep -oE '^create index r[0-9]+' "$HERE/cases.sql" | awk '{print toupper($3)}'); do
  grep -qx "$r" <<<"$created" && { echo "ACCEPTED (should refuse): $r"; bad=1; }
done
for k in $(grep -oE '^create index k[0-9]+' "$HERE/cases.sql" | awk '{print toupper($3)}'); do
  grep -qx "$k" <<<"$created" || { echo "REFUSED (should keep): $k"; bad=1; }
done
echo "refused-by-session: $(grep -c 'depends on the session' "$OUT")"
echo "ALTER section:"; sed -n '/found in review r4: ALTER/,$p' "$OUT" | grep -E '^(alter|Statement|-Expression|-.*session|ALTERED)' 
exit $bad
