#!/bin/bash
# Through a server. A table is moved into a tablespace; then a writer keeps an insert into it
# uncommitted while three sweeps run. Is the old copy in the main file released all the same?
#   busy-writer.sh <engine root> <port>
# Expected with the fix: after the sweeps only the tablespace has the table's rows, the table
# reads 20000 rows (the writer's row is rolled back), no consistency check.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/busy-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
echo "create database '$RDB'; commit;" | $R/bin/isql -q
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; echo "alter table t set tablespace ts; commit;"; } | $R/bin/isql -q $RDB 2>&1 | grep -i rror
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-writer.py $R $RDB 25 > $S/w.out 2>&1 &
W=$!; sleep 3; cat $S/w.out
for n in 1 2 3; do $R/bin/gfix -sweep $RDB 2>&1 | grep -iE "rror|onsist"; done
echo " swept with the writer open: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
wait $W
echo "   read: $(echo "select count(*) from t;" | $R/bin/isql -q $RDB 2>&1 | tr -s ' \n' ' ')"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
