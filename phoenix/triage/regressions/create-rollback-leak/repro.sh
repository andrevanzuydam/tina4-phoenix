#!/bin/bash
# SuperServer, one attachment keeps the database open: CREATE TABLE is rolled back, then three
# sweeps. Are the rolled-back table's RDB$PAGES rows and pages released?
#   repro.sh <engine root> <port>
# Expected: no RDB$PAGES rows for the rolled-back table after the sweeps.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/crbk-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
echo "create database '$RDB'; commit;" | $R/bin/isql -q
( sleep 30 ) | $R/bin/isql -q $RDB > $S/hold.out 2>&1 &
H=$!; sleep 3
printf "set autoddl off;\ncreate table t (id int);\nrollback;\n" | $R/bin/isql -q $RDB 2>&1 | grep -i rror
for n in 1 2 3; do $R/bin/gfix -sweep $RDB 2>&1 | grep -i rror; done
echo " after three sweeps: $(echo "select 'ROWS', rdb\$relation_id, rdb\$page_type from rdb\$pages where rdb\$relation_id >= 128 order by 2, 3;" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
kill $H 2>/dev/null; wait $H 2>/dev/null; sleep 1
echo " after the database closed and opened: $(echo "select 'ROWS', rdb\$relation_id, rdb\$page_type from rdb\$pages where rdb\$relation_id >= 128 order by 2, 3;" | $R/bin/isql -q $RDB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' -)"
