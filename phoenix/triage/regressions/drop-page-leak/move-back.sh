#!/bin/bash
# A table moved into a tablespace and back to the main file while an older transaction keeps the
# drop marker of its first main-file pages pending. When the marker qualifies, is the live table
# left alone? Through a server.   move-back.sh <engine root> <port>
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/moveback-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, rdb\$page_number from rdb\$pages where rdb\$relation_id = 128 order by 2, 3, 4;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$RDB'; commit;" | $R/bin/isql -q
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; } | $R/bin/isql -q $RDB 2>&1 | grep -i rror
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-tra.py $R $RDB 25 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3; cat $S/hold.out
echo "alter table t set tablespace ts; commit;" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
$R/bin/gfix -sweep $RDB 2>&1 | grep -i rror
echo " moved out, swept: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
echo "alter table t set tablespace primary; commit;" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
echo " moved back: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
wait $HOLD; sleep 2
for n in 1 2; do echo " attach $n: $(echo "$peek" | timeout 60 $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
$R/bin/gfix -sweep $RDB 2>&1 | grep -i rror
{ fill u y; echo "$check"; } | timeout 120 $R/bin/isql -q $RDB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
