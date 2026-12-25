#!/bin/bash
# Through a server. An older transaction stays open while a table is moved out and back twice,
# its data changed after each move, and then a move back is rolled back: the main file and the
# tablespace end up holding several old copies, an aborted copy and the live table at once.
# When the older transaction ends and two sweeps run, is every old copy freed and the table whole?
#   move-bounce.sh <engine root> <port>
# Expected on master: the copies' rows and pages stay, the main file holds pointer rows of more
# than one copy. Expected with the move release: while the transaction is held the table reads
# its latest data; afterwards only the tablespace (where the table lives) has rows, one pointer
# and one root row, gfix finds at most master's own tablespace page 1 warning, and the main
# file's free pages take a new table of the same size without growing.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/bounce-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3; select 'PAGES', mon\$pages from mon\$database;"
check() { echo "set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, '$1'), 0, 1)) t_bad from t;" | $R/bin/isql -q $RDB 2>&1 | grep -E 'T_|rror|onsist' | tr -s ' ' | paste -sd';' -; }
echo "create database '$RDB'; commit;" | $R/bin/isql -q
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; } | $R/bin/isql -q $RDB 2>&1 | grep -i rror
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-tra.py $R $RDB 40 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3; cat $S/hold.out
echo "alter table t set tablespace ts; commit; update t set pad = lpad('', 200, 'a'); commit;" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
echo "alter table t set tablespace primary; commit; update t set pad = lpad('', 200, 'b'); commit;" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
echo "alter table t set tablespace ts; commit; update t set pad = lpad('', 200, 'c'); commit;" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
printf "set autoddl off;\nalter table t set tablespace primary;\nrollback;\n" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
$R/bin/gfix -sweep $RDB 2>&1 | grep -i rror
echo " held: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|PAGES|rror' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(check c)"
wait $HOLD; sleep 2
for n in 1 2; do $R/bin/gfix -sweep $RDB 2>&1 | grep -i rror; done
echo " released, swept: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|PAGES|rror' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(check c)"
{ fill u y; echo "$peek"; } | $R/bin/isql -q $RDB 2>&1 | grep -E 'PAGES|rror' | tr -s ' ' | sed 's/^/ after a new table in the main file: /'
echo " gfix: $(timeout 120 $R/bin/gfix -v -full $RDB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-120)"
