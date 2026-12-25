#!/bin/bash
# A table in a tablespace; a move to the main file is rolled back, twice, with reattaches between.
# Is the aborted copy in the main file freed, and the table whole? Embedded.   move-rollback.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/moverb-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, count(*) from rdb\$pages where rdb\$relation_id = 128 group by 2, 3; select 'PAGES', mon\$pages from mon\$database;"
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
SQL
for r in 1 2; do
  printf "set autoddl off;\nalter table t set tablespace primary;\nrollback;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
  for n in 1 2; do echo "$peek" | $R/bin/isql -q $DB > /dev/null 2>&1; done
  echo " rolled back move $r, two opens: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|PAGES|rror' | tr -s ' ' | paste -sd';' -)"
done
echo " read: $(echo "set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist' | tr -s ' ' | paste -sd';' -)"
echo " gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
