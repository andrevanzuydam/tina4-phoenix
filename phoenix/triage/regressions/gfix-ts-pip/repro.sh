#!/bin/bash
# gfix -v -full on a database with a tablespace frees the tablespace's page inventory page.
# Expected: no warning, nothing "fixed", the tablespace keeps working. Embedded.
#   repro.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/tspip-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
echo "create database '$DB'; commit;" | $R/bin/isql -q
$R/bin/isql -q $DB <<SQL 2>&1 | grep -i rror
create tablespace ts file '$S/ts.dat';
commit;
create table t1 (id int) tablespace ts;
commit;
SQL
: > $R/firebird.log
echo "gfix -v -full: $($R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ')"
grep -E "Warning|Error|Validation finished" $R/firebird.log | sed 's/^[[:space:]]*/  log: /'
echo "a new table in the tablespace:"
printf "select count(*) from t1;\ncreate table t2 (id int) tablespace ts;\ncommit;\ninsert into t2 values (1);\ncommit;\n" | $R/bin/isql -q $DB 2>&1 | sed 's/^/  /' | head -6
echo "gfix -v -full again: $($R/bin/gfix -v -full -n $DB 2>&1 | tr -s ' \t\n' ' ')"
