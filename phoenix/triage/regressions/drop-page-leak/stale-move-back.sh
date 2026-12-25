#!/bin/bash
# Today's master, SuperServer, database held open with no transaction: a table is moved from the
# main file into a tablespace and swept, so its old main-file pages are freed while known and
# their RDB$PAGES rows stay without a marker. A new table u reuses those pages. Then <engine>
# moves the table back into the main file and two sweeps run: the leftover rows become an old
# copy - are u's pages left alone, and is every table whole?
#   stale-move-back.sh <master root> <master port> <engine>
# Expected with the move release: the old-copy check finds u's pages and frees nothing, the
# leftover rows go, t and u read whole, gfix finds nothing new.
OLD=$1; P=$2; NEW=$3; S=/private/tmp/claude-501/s/708443145185/scratchpad/stalemb-$(basename $NEW); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3, 4;"
check="set list on; select (select count(*) from t) t_rows, (select count(*) from u) u_rows, (select sum(iif(pad = lpad('', 200, 'y'), 0, 1)) from u) u_bad from rdb\$database;"
echo "create database '$RDB'; commit;" | $OLD/bin/isql -q
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold.py $OLD $RDB 90 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; echo "alter table t set tablespace ts; commit;"; } | $OLD/bin/isql -q $RDB 2>&1 | grep -i rror
for i in 1 2 3; do $OLD/bin/gfix -sweep $RDB 2>&1 | grep -i rror; done
echo " master after the move and sweeps: $(echo "$peek" | $OLD/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
fill u y | $OLD/bin/isql -q $RDB 2>&1 | grep -i rror
kill $HOLD 2>/dev/null; wait $HOLD 2>/dev/null; sleep 1
export FIREBIRD=$NEW
for n in 1 2; do echo " $(basename $NEW) attach $n: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
echo "alter table t set tablespace primary; commit;" | $NEW/bin/isql -q $DB 2>&1 | grep -i rror
echo " moved back: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
for i in 1 2; do $NEW/bin/gfix -sweep $DB 2>&1 | grep -i rror; done
echo " swept: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
{ fill w z; echo "$check"; } | $NEW/bin/isql -q $DB 2>&1 | grep -E '_ROWS|_BAD|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
echo " gfix: $(timeout 120 $NEW/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-200)"
echo " consistency checks: $(grep -ci 'consistency check' $NEW/firebird.log)"
