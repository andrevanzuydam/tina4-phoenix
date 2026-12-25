#!/bin/bash
# A table moved into a tablespace, updated there, its old main-file copy's marker left to qualify,
# then moved back. Does the table read its own data, and are the old copy's rows gone? Embedded.
#   move-twice.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/move2-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, rdb\$page_number from rdb\$pages where rdb\$relation_id = 128 order by 2, 3, 4;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'u'), 0, 1)) t_not_updated from t;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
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
alter table t set tablespace ts;
commit;
update t set pad = lpad('', 200, 'u');
commit;
SQL
for n in 1 2 3; do echo "$peek" | $R/bin/isql -q $DB > /dev/null 2>&1; done
echo " moved out and updated, three opens: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
echo "alter table t set tablespace primary; commit;" | $R/bin/isql -q $DB 2>&1 | grep -i rror
for n in 1 2; do echo "$peek" | $R/bin/isql -q $DB > /dev/null 2>&1; done
echo " moved back, two opens: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
echo " read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo " gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
