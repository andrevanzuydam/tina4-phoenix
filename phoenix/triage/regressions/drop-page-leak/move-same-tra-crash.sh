#!/bin/bash
# One transaction moves a table into a tablespace and back, and the process is killed before
# the transaction ends, so it is dead at the next open. Then two sweeps and a new table in the
# main file. Is the table, which never left the main file, whole? Embedded.
#   move-same-tra-crash.sh <engine root>
# Expected on master: 20000 rows, the copies leak. Expected with a correct move release:
# 20000 rows and no consistency check. Since 6c846a94e5 the second move is refused
# (isc_dyn_ts_move_back), so only the first move's copy is left to free.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/sametracrash-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; } | $R/bin/isql -q $DB 2>&1 | grep -i rror
mkfifo $S/in
$R/bin/isql -q $DB < $S/in > $S/crash.out 2>&1 &
I=$!; exec 3> $S/in
printf "set autoddl off;\nalter table t set tablespace ts;\nalter table t set tablespace primary;\nselect 'MOVED' from rdb\$database;\n" >&3
for n in $(seq 1 30); do grep -q MOVED $S/crash.out && break; sleep 1; done
kill -9 $I; exec 3>&-; wait $I 2>/dev/null
echo " killed after the two moves: $(grep -ciE 'rror' $S/crash.out) errors"
echo " next open: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
fill u y | $R/bin/isql -q $DB 2>&1 | grep -iE "rror|onsist" | head -2
echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | cut -c1-200)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full -n $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
