#!/bin/bash
# SuperServer: a table in tablespace TS is dropped; another transaction drops TS and stays
# uncommitted while a sweep runs; then it commits.   ts-drop-race.sh <engine root> <port>
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/tsrace-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3; select 'TS', count(*) from rdb\$tablespaces where rdb\$tablespace_name = 'TS';"
echo "create database '$RDB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $RDB <<SQL 2>&1 | grep -i rror
create tablespace ts file '$S/ts.dat';
commit;
create table t (id int, pad varchar(200)) tablespace ts;
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end
end^
set term ;^
commit;
drop table t;
commit;
SQL
for n in 1 2; do echo "$peek" | $R/bin/isql -q $RDB > /dev/null 2>&1; done
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-drop-ts.py $R $RDB 8 ${3:-commit} > $S/drop.out 2>&1 &
D=$!; sleep 3; cat $S/drop.out
echo " sweep during the uncommitted drop: $($R/bin/gfix -sweep $RDB 2>&1 | tr -s ' \n' ' ' | cut -c1-120) rc $?"
echo " rows during the drop: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|TS|rror' | tr -s ' ' | paste -sd';' -)"
wait $D; cat $S/drop.out | tail -1
for n in 1 2; do echo " after the drop, attach $n: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|TS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
$R/bin/gfix -sweep $RDB 2>&1 | grep -iE rror | head -2
echo " after a sweep: $(echo "$peek" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|TS|rror' | tr -s ' ' | paste -sd';' -)"
echo " gfix: $(timeout 120 $R/bin/gfix -v -full $RDB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
