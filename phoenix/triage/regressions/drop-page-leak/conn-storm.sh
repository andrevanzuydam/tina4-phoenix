#!/bin/bash
# Classic (embedded, separate processes). A table was moved into a tablespace while an older
# transaction stays open, so its markers wait. A writer inserts into it in NO WAIT transactions
# while 60 new connections open the database one after another (each runs the marker scan).
# How many of the writer's statements fail on a lock conflict?   conn-storm.sh <engine root>
# Expected with the fix: none - a scan with nothing due takes no relation lock.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/storm-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
grep -q '^ServerMode = Classic' $R/firebird.conf || echo 'ServerMode = Classic' >> $R/firebird.conf
echo "create database '$DB'; commit;" | $R/bin/isql -q
printf "create tablespace ts file '$S/ts.dat';\ncommit;\ncreate table t (id int, pad varchar(200));\ncommit;\ninsert into t values (0, 'x');\ncommit;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
~/projects/tina4-phoenix/phoenix/bench/.venv/bin/python $(dirname $0)/hold-tra.py $R $DB 90 > $S/hold.out 2>&1 &
HOLD=$!; sleep 3; cat $S/hold.out
echo "alter table t set tablespace ts; commit;" | $R/bin/isql -q $DB 2>&1 | grep -i rror
for n in 1 2; do echo "select 1 from rdb\$database;" | $R/bin/isql -q $DB > /dev/null 2>&1; done
echo " markers: $(echo "select 'M', rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id = 128 and rdb\$page_type > 255 group by 2;" | $R/bin/isql -q $DB 2>&1 | grep -E '^M|rror' | tr -s ' ' | paste -sd';' -)"
{ for i in $(seq 1 400); do printf "set transaction no wait;\ninsert into t values ($i, 'y');\ncommit;\n"; done; } > $S/writer.sql
$R/bin/isql -q $DB -i $S/writer.sql > $S/writer.out 2>&1 &
W=$!
for i in $(seq 1 60); do echo "select 1 from rdb\$database;" | $R/bin/isql -q $DB > /dev/null 2>&1; done
wait $W
echo " writer statements failed: $(grep -c 'Statement failed' $S/writer.out), lock conflicts: $(grep -ci 'lock conflict\|lock time-out\|Acquire lock' $S/writer.out)"
kill $HOLD 2>/dev/null; wait $HOLD 2>/dev/null
echo " rows: $(echo "select count(*) from t;" | $R/bin/isql -q $DB 2>&1 | tr -s ' \n' ' ')"
sed -i '' '/^ServerMode = Classic$/d' $R/firebird.conf
