#!/bin/bash
# RDB$PAGES rows left by today's master after it really freed a dropped table's pages
# (SuperServer, pages known, marker handled by sweep): does the next engine free them again?
#   stale.sh <master engine root> <master port> <engine to open it with>
OLD=$1; P=$2; NEW=$3; S=/private/tmp/claude-501/s/708443145185/scratchpad/stale-$(basename $NEW); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3;"
echo "create database '$RDB'; commit;" | $OLD/bin/isql -q
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold.py $OLD $RDB 60 > $S/hold.out 2>&1 &   # holds the database open, no transaction
HOLD=$!; sleep 3; cat $S/hold.out
{ fill t x; echo "drop table t; commit;"; } | $OLD/bin/isql -q $RDB 2>&1 | grep -i rror
for i in 1 2; do $OLD/bin/gfix -sweep $RDB 2>&1 | grep -i rror; done
echo " master, after two sweeps: $(echo "$peek" | $OLD/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
fill u y | $OLD/bin/isql -q $RDB 2>&1 | grep -i rror
kill $HOLD 2>/dev/null; wait $HOLD 2>/dev/null; sleep 1
export FIREBIRD=$NEW
for n in 1 2; do echo " $(basename $NEW) attach $n: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
{ fill w z; echo "set list on; select count(*) u_rows, sum(iif(pad = lpad('', 200, 'y'), 0, 1)) u_bad from u;"; } | $NEW/bin/isql -q $DB 2>&1 | grep -E 'U_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
echo " gfix: $(timeout 120 $NEW/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-200)"
