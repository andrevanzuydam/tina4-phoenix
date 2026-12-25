#!/bin/bash
# Through a server, as firebird-qa core_2879: one attachment creates and drops global temporary
# tables in autonomous transactions while sweeps run. Does the server survive?
#   gtt-sweep-race.sh <engine root> <port>
# Expected: every sweep finishes, the server stays up, no consistency check.
R=$1; P=$2; S=/private/tmp/claude-501/s/708443145185/scratchpad/gttrace-$(basename $R); rm -rf $S; mkdir -p $S
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey; DB=$S/test.fdb; RDB=localhost/$P:$DB
echo "create database '$RDB'; commit;" | $R/bin/isql -q
cat > $S/loop.sql <<'SQL'
set term ^;
execute block as
    declare i int = 1;
    declare s varchar(32);
begin
    while (i < 3000) do
    begin
        s = 'tmp' || :i;
        execute statement 'create global temporary table ' || :s || ' (id int)' with autonomous transaction;
        execute statement 'drop table ' || :s with autonomous transaction;
        i = i + 1;
    end
end ^
set term ;^
SQL
$R/bin/isql -q $RDB -i $S/loop.sql > $S/loop.out 2>&1 &
L=$!; sleep 2
ok=0; for n in $(seq 1 8); do $R/bin/gfix -sweep $RDB > $S/sweep.out 2>&1 && ok=$((ok + 1)); sleep 0.5; done
wait $L
echo " sweeps that finished: $ok of 8; loop: $(grep -ciE 'rror|fail' $S/loop.out) error lines"
echo " server answers: $(echo "select 'UP' from rdb\$database;" | timeout 20 $R/bin/isql -q $RDB 2>&1 | grep -c UP)"
echo " consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
