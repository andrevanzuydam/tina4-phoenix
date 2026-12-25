#!/bin/bash
# A table in a tablespace is moved to the main file; its old copy waits in the tablespace (those
# are released only by a sweep). gfix -v -full frees that copy's pages as orphans. The table
# moves back into the tablespace and may take those very pages. Then two sweeps. Is the table
# whole? Embedded.   move-validate-ts.sh <engine root>
# Expected on master: 20000 rows. Expected with the move release: 20000 rows, the leftover rows
# go without freeing the live table's pages, no consistency check.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/movevalts-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, rdb\$page_number from rdb\$pages where rdb\$relation_id = 129 order by 2, 3, 4;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
create tablespace ts file '$S/ts.dat';
commit;
create table k (id int) tablespace ts;
commit;
SQL
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
select count(*) from k;
create table t (id int, pad varchar(200)) tablespace ts;
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end
end^
set term ;^
commit;
alter table t set tablespace primary;
commit;
SQL
echo " moved to the main file: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
echo " gfix: $($R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-100)"
printf "select count(*) from k;\nalter table t set tablespace ts;\ncommit;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
echo " moved back: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
