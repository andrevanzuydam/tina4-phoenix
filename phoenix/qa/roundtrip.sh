#!/usr/bin/env bash
# #2472 round trip inside a released image: init a database, isql -x it, replay the script into a fresh database,
# then run the check script there.   roundtrip.sh <tag>   (2.5.9 = jacobalberty/firebird:2.5.9-ss over localhost)
set -uo pipefail
D="$(cd "$(dirname "$0")" && pwd)"; T="$1"
INNER='
  set -u
  $ISQL -q $AUTH <<SQL
create database '"'"'${PFX}/tmp/a.fdb'"'"';
$INIT
SQL
  $ISQL -x $AUTH ${PFX}/tmp/a.fdb > /tmp/meta.sql
  echo "--- extracted CREATE TABLE ORDERS:"; grep -A4 "CREATE TABLE ORDERS" /tmp/meta.sql
  echo "create database '"'"'${PFX}/tmp/b.fdb'"'"';" | $ISQL -q $AUTH
  echo "--- replay:"; $ISQL -q $AUTH ${PFX}/tmp/b.fdb < /tmp/meta.sql 2>&1
  echo "--- check:"; $ISQL -q $AUTH ${PFX}/tmp/b.fdb <<< "$CHECK" 2>&1
'
if [[ "$T" == 2.5.9 ]]; then
  C=$(docker run -d --rm --platform linux/amd64 -e ISC_PASSWORD=masterkey jacobalberty/firebird:2.5.9-ss); sleep 15
  echo "== 2.5.9-ss"
  docker exec -e INIT="$(cat "$D/r2035_init_script.sql")" -e CHECK="$(cat "$D/r2035_check_script.sql")" -e ISQL=/usr/local/firebird/bin/isql -e AUTH="-user SYSDBA -password masterkey" -e PFX=localhost: "$C" bash -c "$INNER"
  docker stop -t 2 "$C" >/dev/null
else
  case "$T" in 5*) PLAT=() ;; *) PLAT=(--platform linux/amd64) ;; esac
  echo "== $T"
  docker run --rm -e INIT="$(cat "$D/r2035_init_script.sql")" -e CHECK="$(cat "$D/r2035_check_script.sql")" ${PLAT[@]+"${PLAT[@]}"} -e ISQL=/opt/firebird/bin/isql -e AUTH="-user SYSDBA" -e PFX= --entrypoint bash "firebirdsql/firebird:$T" -c "$INNER"
fi
