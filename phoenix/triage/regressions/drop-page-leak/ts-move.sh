#!/bin/bash
# A table moved into a tablespace and back to the main file, then three attachments:
# is the live table still whole? Embedded.   ts-move.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad; DB=$S/move-$(basename $R).fdb; TS=$S/move-$(basename $R).dat
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
rm -f $DB $TS; echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -iE "rror|fail" | head -3
create tablespace ts file '$TS';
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
alter table t set tablespace primary;
commit;
SQL
for n in 1 2 3 4; do echo " attach $n: $(timeout 60 $R/bin/isql -q $DB <<'SQL' 2>&1 | grep -E 'CNT|rror|onsist|corrupt|ROWS|RDB.PAGE|CONSTANT' | tr -s ' ' | paste -sd';' -
set list on;
select count(*) cnt from t;
select 'ROWS', rdb$page_type, rdb$tablespace_id, rdb$page_sequence, rdb$page_number from rdb$pages where rdb$relation_id = 128 order by 2, 3;
SQL
)"; done
echo " refill: $(timeout 120 $R/bin/isql -q $DB <<'SQL' 2>&1 | grep -E 'CNT|rror|onsist|corrupt|wrong' | tr -s ' ' | paste -sd';' -
create table u (id int, pad varchar(200));
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into u values (:i, lpad('', 200, 'y')); i = i + 1; end
end^
set term ;^
commit;
set list on;
select count(*) cnt, sum(iif(pad = lpad('', 200, 'x'), 0, 1)) bad from t;
select count(*) cnt from u;
SQL
)"
echo " gfix: $(timeout 60 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ')"
