#!/bin/bash
# Classic: another process drops tablespace TS and stays uncommitted while this one sweeps,
# then the drop commits or rolls back. Embedded, ServerMode = Classic.
#   ts-drop-race-classic.sh <engine root> [commit|rollback]
R=$1; END=${2:-rollback}; S=/private/tmp/claude-501/s/708443145185/scratchpad/tsracec-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
grep -q '^ServerMode = Classic' $R/firebird.conf || echo 'ServerMode = Classic' >> $R/firebird.conf
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3; select 'TS', count(*) from rdb\$tablespaces where rdb\$tablespace_name = 'TS';"
echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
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
for n in 1 2; do echo "$peek" | $R/bin/isql -q $DB > /dev/null 2>&1; done
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-drop-ts.py $R $DB 10 $END > $S/drop.out 2>&1 &
D=$!; sleep 4; cat $S/drop.out
echo " sweep in another process during the drop: $($R/bin/gfix -sweep $DB 2>&1 | tr -s ' \n' ' ' | cut -c1-120)"
echo " rows during the drop: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|TS|rror' | tr -s ' ' | paste -sd';' -)"
wait $D; tail -1 $S/drop.out
$R/bin/gfix -sweep $DB 2>&1 | grep -iE rror | head -2
echo " after the drop and a sweep: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|TS|rror' | tr -s ' ' | paste -sd';' -)"
sed -i '' '/^ServerMode = Classic$/d' $R/firebird.conf
