#!/bin/bash
# A table in a tablespace is dropped, then the tablespace file is missing at the next database
# opens; then the file comes back and a sweep runs. Embedded.   ts-missing.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/tsmiss-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb; TS=$S/ts.dat
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
create tablespace ts file '$TS';
commit;
create table keep (id int) tablespace ts;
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
echo "$peek" | $R/bin/isql -q $DB > /dev/null 2>&1        # marker 256 -> 257
mv $TS $TS.away
for n in 1 2; do echo " file missing, attach $n: $(echo "$peek" | timeout 60 $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|I/O|open' | tr -s ' ' | paste -sd';' - | cut -c1-160)"; done
echo " file missing, sweep: $($R/bin/gfix -sweep $DB 2>&1 | tr -s ' \n' ' ' | cut -c1-120) rc $?"
echo " file missing, after the sweep: $(echo "$peek" | timeout 60 $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|I/O' | tr -s ' ' | paste -sd';' - | cut -c1-160)"
mv $TS.away $TS
echo " file back, attach: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
$R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror" | head -2
echo " after a sweep: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
printf "select count(*) from keep;\ncreate table u (id int, pad varchar(200)) tablespace ts;\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into u values (:i, lpad('', 200, 'y')); i = i + 1; end end^\nset term ;^\ncommit;\n" | $R/bin/isql -q $DB > /dev/null 2>&1
echo " a new table of the same size in the tablespace: file $(( $(stat -f %z $TS) / 8192 )) pages"
echo " gfix: $(timeout 120 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
