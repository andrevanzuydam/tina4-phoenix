#!/bin/bash
# A table moved from the main file into a tablespace and back, with a sweep after each move.
# Are the old copy's RDB$PAGES rows and pages released, and is the table whole? Embedded.
#   move-release.sh <engine root>
# Expected on master and on fix-9496 up to v19: the old rows stay, gfix counts orphan pages.
# Expected with the move release: after each sweep only the current page space has rows,
# gfix finds nothing, the table reads 20000 rows.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/moverel-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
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
step() {
  echo "$1" | $R/bin/isql -q $DB 2>&1 | grep -i rror
  for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -i rror; done
  echo " $2: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
  echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist' | tr -s ' ' | paste -sd';' -)"
  echo "   gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-120)"
}
step "alter table t set tablespace ts; commit;" "moved out, swept"
step "alter table t set tablespace primary; commit;" "moved back, swept"
