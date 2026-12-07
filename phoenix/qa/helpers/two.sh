#!/usr/bin/env bash
# two.sh <label> <image> <isql> <dbdir> [docker run args...]
# #3647 with two isql processes against a server in one container: a control, then the reporter's case.
set -uo pipefail
LABEL=$1; IMG=$2; ISQL=$3; DIR=$4; shift 4
NAME="w2two$$"
docker run -d --name "$NAME" "$@" "$IMG" >/dev/null
trap 'docker rm -f "$NAME" >/dev/null 2>&1' EXIT
sleep ${BOOT:-25}
DB="localhost:$DIR/t3647.fdb"; C="user 'SYSDBA' password 'masterkey'"
X() { timeout ${XT:-90} docker exec -i "$NAME" "$ISQL" -q; }
T() { date +%s; }
echo "===== $LABEL"
X <<SQL
create database '$DB' $C;
set list on;
select rdb\$get_context('SYSTEM','ENGINE_VERSION') ver from rdb\$database;
CREATE TABLE TESTIT (ID INTEGER NOT NULL, SEQ BIGINT NOT NULL, TEXT VARCHAR(100));
CREATE TABLE CTRL (ID INTEGER);
CREATE TABLE PLAIN (ID INTEGER NOT NULL, SEQ BIGINT NOT NULL, TEXT VARCHAR(100));
commit;
SET TERM ^ ;
CREATE TRIGGER TESTIT_AI0 FOR TESTIT ACTIVE AFTER INSERT POSITION 0 AS
begin
  UPDATE TESTIT SET TEXT=new.TEXT WHERE SEQ=new.SEQ and ID<>NEW.ID;
end^
execute block as declare i int = 0; begin while (i < 100) do begin insert into ctrl values (:i); i = i + 1; end end^
SET TERM ; ^
commit;
SQL
drop_try() { # $1 table, $2 tag
  local t0=$(T)
  X <<SQL 2>&1 | sed "s/^/  [$2] /"
connect '$DB' $C;
set list on;
select count(*) other_atts from mon\$attachments where mon\$attachment_id <> current_connection and mon\$system_flag = 0;
set autoddl off;
set transaction no wait;
drop table $1;
commit;
rollback;
select count(*) ${1}_left from rdb\$relations where rdb\$relation_name = '$1';
SQL
  echo "  [$2] took $(( $(T) - t0 ))s"
}
echo "--- control: session 1 runs a 20 s PSQL loop reading CTRL; session 2 drops CTRL with no wait at ~5 s"
( { cat <<SQL
connect '$DB' $C;
set term ^ ;
execute block as declare n int; declare t0 timestamp; begin
  t0 = cast('now' as timestamp);
  while (datediff(millisecond from t0 to cast('now' as timestamp)) < 20000) do select count(*) from ctrl into :n;
end^
set term ; ^
commit;
select 1 from rdb\$database;
SQL
sleep 40; } | X 2>&1 | sed 's/^/  [s1-ctrl] /' & )
sleep 5
drop_try CTRL during-loop
echo "--- control, part 2: after the loop ends (session 1 still attached), drop again"
sleep 20
drop_try CTRL after-loop
echo "--- control, negative: PLAIN has no trigger; session 1 inserts, commits, stays attached; session 2 drops PLAIN"
( { echo "connect '$DB' $C;"; echo "insert into plain values (1, 1, 'Test 1'); commit; select 1 from rdb\$database;"; sleep 30; } | X 2>&1 | sed 's/^/  [s1-plain] /' & )
sleep 6
drop_try PLAIN plain
sleep 26
echo "--- reporter: session 1 inserts into TESTIT, commits, stays attached; session 2 drops TESTIT (no wait)"
( { echo "connect '$DB' $C;"; echo "insert into testit values (1, 1, 'Test 1'); commit; select 1 from rdb\$database;"; sleep 30; } | X 2>&1 | sed 's/^/  [s1-rep] /' & )
sleep 6
drop_try TESTIT reporter-nowait
echo "--- reporter, with wait (as the reporter ran it): drop blocks until session 1 leaves?"
sleep 26
( { echo "connect '$DB' $C;"; echo "insert into testit values (2, 2, 'Test 2'); commit; select 1 from rdb\$database;"; sleep 30; } | X 2>&1 | sed 's/^/  [s1-rep2] /' & )
sleep 6
t0=$(T); X <<SQL 2>&1 | sed "s/^/  [reporter-wait] /"
connect '$DB' $C;
drop table testit;
commit;
set list on;
select count(*) testit_left from rdb\$relations where rdb\$relation_name = 'TESTIT';
SQL
echo "  [reporter-wait] took $(( $(T) - t0 ))s"
sleep 1
