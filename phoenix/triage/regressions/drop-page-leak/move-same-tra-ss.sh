#!/bin/bash
# SuperServer, the database held open throughout: one transaction moves a table into a
# tablespace and back and rolls back; two sweeps; then 20000 more rows go into the table
# through the running server; then the server restarts. Are all 40000 rows there and the
# pages consistent?   move-same-tra-ss.sh <engine root> <port>
# Expected on master: 40000 rows, leaks only. Expected with a correct move release: the same,
# no consistency check.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/sametrass-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
QA=~/projects/tina4-phoenix/phoenix/qa/qa.sh
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
more="set term ^; execute block as declare i int = 0; begin while (i < 20000) do begin insert into t values (20000 + :i, lpad('', 200, 'x')); i = i + 1; end end^ set term ;^ commit;"
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$RDB'; commit;" | $R/bin/isql -q
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold.py $R $RDB 40 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; } | $R/bin/isql -q $RDB 2>&1 | grep -i rror
printf "set autoddl off;\nalter table t set tablespace ts;\nalter table t set tablespace primary;\nrollback;\n" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
for n in 1 2; do $R/bin/gfix -sweep $RDB 2>&1 | grep -iE "rror|onsist"; done
echo " rolled back, swept: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo "$more" | $R/bin/isql -q $RDB 2>&1 | grep -iE "rror|onsist" | head -3
echo "   read in the running server: $(echo "$check" | $R/bin/isql -q $RDB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
kill $HOLD 2>/dev/null; wait $HOLD 2>/dev/null
$QA stop $R > /dev/null 2>&1; $QA start $R > /dev/null 2>&1; sleep 1
echo "   read after a restart: $(echo "$check" | $R/bin/isql -q $RDB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $RDB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
