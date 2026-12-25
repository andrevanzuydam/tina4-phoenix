#!/bin/bash
# One transaction creates a table, fills it, moves it into a tablespace and back (as firebird-qa
# test_create_table_ts_alter_table_drop_ts does with autoddl off), and then commits, rolls back,
# or is killed. Then two sweeps. Embedded.   move-created-tra.sh <engine root> commit|rollback|kill
# Expected: commit - the table reads 20000 rows, only its main-file rows are left; rollback and
# kill - the table is gone and so are all its rows; gfix finds nothing; no consistency check.
R=$1; END=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/createdtra-$(basename $R)-$END; rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3, 4 order by 2, 3, 4;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
echo "create tablespace ts file '$S/ts.dat'; commit;" | $R/bin/isql -q $DB 2>&1 | grep -i rror
body="set autoddl off;
create table t (id int, pad varchar(200));
set term ^;
execute block as declare i int = 0; begin while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end end^
set term ;^
alter table t set tablespace ts;
alter table t set tablespace primary;
select 'MOVED' from rdb\$database;"
if [ "$END" = kill ]; then
  mkfifo $S/in; $R/bin/isql -q $DB < $S/in > $S/out 2>&1 & I=$!; exec 3> $S/in
  printf "%s\n" "$body" >&3
  for n in $(seq 1 30); do grep -q MOVED $S/out && break; sleep 1; done
  kill -9 $I; exec 3>&-; wait $I 2>/dev/null
else
  printf "%s\n%s;\n" "$body" "$END" | $R/bin/isql -q $DB > $S/out 2>&1
fi
echo " moves: $(grep -ciE 'Cannot move|rror' $S/out) errors"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(echo "set list on; select count(*) t_rows from t;" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_ROWS|Table unknown|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full -n $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
