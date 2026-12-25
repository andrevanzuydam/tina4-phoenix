#!/bin/bash
# A move into a tablespace is rolled back, then tried again and rolled back again; then two
# sweeps. The second move's own marker scan runs while RDB$RELATIONS holds its uncommitted
# new tablespace name. Is the table, still in the main file, left whole? Embedded.
#   [ONE=1] move-retry.sh <engine root>
# Expected on master: the table reads 20000 rows (master releases nothing). Expected with a
# correct move release: the same, the aborted copies in the tablespace freed, no consistency
# check. A wrong release would free the live main-file copy: errors or a short count.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/retry-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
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
SQL
# ONE=1: both moves in one attachment, so no database open processes the first one's markers
if [ "${ONE:-0}" = 1 ]; then printf "set autoddl off;\nalter table t set tablespace ts;\nrollback;\nalter table t set tablespace ts;\nrollback;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
else for n in 1 2; do printf "set autoddl off;\nalter table t set tablespace ts;\nrollback;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror; done; fi
echo " two rolled-back moves: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' -)"
echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
