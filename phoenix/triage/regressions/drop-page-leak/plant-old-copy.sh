#!/bin/bash
# Test build plant-9496 only. A move writes, besides its own rows, an old-copy row that names
# the new copy's own root and first pointer page - the worst coincidence validation's orphan
# fixes could leave. The table moves from a tablespace into the main file. Then two sweeps and a
# new table in the main file, which takes any pages freed there. Is the moved table whole? Embedded.
#   plant-old-copy.sh <plant engine root> [nocross]
# Expected with the live-page cross-check: 20000 rows, the planted row erased, nothing freed.
# Expected with it switched off (nocross): the live copy is freed - errors, a consistency check.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/plant-$(basename $R)-${2:-cross}; rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
[ "$2" = nocross ] && export FB9496_NOCROSS=1
peek="select 'ROWS', rdb\$page_type, rdb\$tablespace_id, rdb\$page_sequence, rdb\$page_number from rdb\$pages where rdb\$relation_id = 128 order by 2, 3;"
check="set list on; select count(*) t_rows, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) t_bad from t;"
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
echo "alter table t set tablespace primary; commit;" | FB9496_PLANT=1 $R/bin/isql -q $DB 2>&1 | grep -i rror
echo " moved, planted: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
for n in 1 2; do $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror|onsist"; done
echo " swept: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"
printf "create table u (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into u values (:i, lpad('', 200, 'y')); i = i + 1; end end^\nset term ;^\ncommit;\n" | $R/bin/isql -q $DB 2>&1 | grep -iE "rror|onsist" | head -2
echo "   read: $(echo "$check" | $R/bin/isql -q $DB 2>&1 | grep -E 'T_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | cut -c1-200)"
echo "   consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
