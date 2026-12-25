#!/bin/bash
# Through a server. A move into a tablespace is rolled back; a second move stays uncommitted
# while another attachment runs a sweep, and then rolls back too. Then two more sweeps.
# RDB$RELATIONS holds the second move's uncommitted tablespace name during the first sweep.
# Is the table, still in the main file, left whole?   move-retry-race.sh <engine root> <port>
# Expected on master: 20000 rows (master releases nothing). Expected with a correct move
# release: 20000 rows, aborted copies freed, no consistency check.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/retryrace-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$RDB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $RDB <<SQL 2>&1 | grep -i rror
create tablespace ts file '$S/ts.dat';
commit;
create table t (id int, pad varchar(200));
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end
end^
set term ;^
commit;
SQL
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-move.py $R $RDB 10 > $S/move.out 2>&1 &
M=$!; sleep 4; cat $S/move.out
echo " sweep during the second move: $($R/bin/gfix -sweep $RDB 2>&1 | tr -s ' \n' ' ' | cut -c1-120)"
echo " rows during the second move: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
wait $M; cat $S/move.out | tail -1; sleep 1
for n in 1 2; do $R/bin/gfix -sweep $RDB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(echo "$check" | $R/bin/isql -q $RDB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $RDB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
