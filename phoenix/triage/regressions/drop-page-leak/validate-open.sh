#!/bin/bash
# gfix -v -full on a database a SuperServer already has open, after a DROP TABLE whose marker
# qualifies: what does validation report?   validate-open.sh <engine root> <port>
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/valopen-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
echo "create database '$RDB'; commit;" | $R/bin/isql -q
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold.py $R $RDB 40 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3
printf "create table t (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end end^\nset term ;^\ncommit;\ndrop table t;\ncommit;\n" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
for n in 1 2; do echo "select 1 from rdb\$database;" | $R/bin/isql -q $RDB > /dev/null 2>&1; done
echo " gfix -v -full -n, database open: $($R/bin/gfix -v -full -n $RDB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
kill $HOLD 2>/dev/null; wait $HOLD 2>/dev/null
