#!/bin/bash
# Several Classic processes open the database at the same moment, while 10 dropped tables
# wait to be freed: is each table's pages freed once? Embedded, ServerMode = Classic.
#   race.sh <engine root> [rounds] [processes]
R=$1; ROUNDS=${2:-5}; N=${3:-8}; D=$(cd "$(dirname "$0")" && pwd)
DB=/private/tmp/claude-501/s/708443145185/scratchpad/race-$(basename $R).fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
grep -q '^ServerMode = Classic' $R/firebird.conf || echo 'ServerMode = Classic' >> $R/firebird.conf
rm -f $DB; echo "create database '$DB'; commit;" | $R/bin/isql -q
for r in $(seq 1 $ROUNDS); do
  p1=$($R/bin/isql -q $DB -i $D/cycles10.sql 2>&1 | grep -E '^pages|rror|consist' | tr -s ' ')
  $R/bin/isql -q $DB -i $D/peek.sql > /dev/null 2>&1
  pids=""; for i in $(seq 1 $N); do ( timeout 60 $R/bin/isql -q $DB -i $D/peek.sql > $DB.$i.out 2>&1 ) & pids="$pids $!"; done
  wait $pids
  errs=$(cat $DB.*.out | grep -ciE 'rror|consist|corrupt')
  echo "round $r: after cycles $p1; $N parallel opens, $errs error lines; now $($R/bin/isql -q $DB -i $D/peek.sql 2>&1 | grep -E '^pages|rror' | tr -s ' ' | head -1)"
done
echo "gfix -v -full: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ')"
sed -i '' '/^ServerMode = Classic$/d' $R/firebird.conf
rm -f $DB.*.out
