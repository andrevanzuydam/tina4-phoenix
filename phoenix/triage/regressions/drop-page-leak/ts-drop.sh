#!/bin/bash
# A table in a tablespace is dropped; with DROP=1 the tablespace is dropped too before the
# next database open. Then three attachments, then gfix. Embedded.
#   ts-drop.sh <engine root> [DROP=0|1]
R=$1; DROPTS=${2:-1}; S=/private/tmp/claude-501/s/708443145185/scratchpad
DB=$S/ts-$(basename $R)-$DROPTS.fdb; TS=$S/ts-$(basename $R)-$DROPTS.dat
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
rm -f $DB $TS; echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -iE "rror|fail|ts_" | head -3
create tablespace ts file '$TS';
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
[ "$DROPTS" = 1 ] && echo "drop tablespace ts; commit;" | $R/bin/isql -q $DB 2>&1 | head -3
for n in 1 2 3; do echo " attach $n: $(timeout 30 $R/bin/isql -q $DB -i ${0%/*}/peek.sql 2>&1 | grep -E '^rows|^pages|rror|ablespace' | tr -s ' ' | paste -sd';' -)"; done
echo " gfix: $(timeout 60 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ')"
[ -f $TS ] && echo " tablespace file: $(stat -f %z $TS) bytes"
