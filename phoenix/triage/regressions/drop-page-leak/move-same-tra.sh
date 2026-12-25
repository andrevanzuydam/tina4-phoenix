#!/bin/bash
# One transaction moves a table into a tablespace and back, then rolls back; then two sweeps,
# a new table in the main file, and a reopen. Is the table, which never left the main file,
# whole? Embedded.   move-same-tra.sh <engine root>
# Expected on master: 20000 rows, the aborted copies leak. Expected with a correct move
# release: 20000 rows and no consistency check; the main-file copy must never be freed.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/sametra-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
{ echo "create tablespace ts file '$S/ts.dat'; commit;"; fill t x; } | $R/bin/isql -q $DB 2>&1 | grep -i rror
printf "set autoddl off;\nalter table t set tablespace ts;\nalter table t set tablespace primary;\nrollback;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
echo " rolled back: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
fill u y | $R/bin/isql -q $DB 2>&1 | grep -iE "rror|onsist"
echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
