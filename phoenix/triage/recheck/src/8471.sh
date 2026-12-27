#!/usr/bin/env bash
# Issue 8471 RECREATE VIEW fails with "View ... does not exist" after backup/restore (6.0 regression).
# Our log: Fixed - on master the restored database recreates the view and selects from it.
# Reporter's steps, embedded: create view, gbak -b | gbak -rep, recreate view on the restored database.
# Expected: gbak both rc=0; RECREATE VIEW on the restored database succeeds; select from it returns X = 1.
set -u; R="${1:?engine root}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cat <<SQL | "$R/bin/isql" -q -user SYSDBA 2>&1
set bail on;
create database '$W/t.fdb' user SYSDBA;
recreate view v_data as select 1 x from rdb\$database;
commit;
SQL
"$R/bin/gbak" -b -user SYSDBA "$W/t.fdb" stdout | "$R/bin/gbak" -rep -user SYSDBA stdin "$W/r.fdb"; echo "gbak pipe rc=${PIPESTATUS[0]}/${PIPESTATUS[1]}"
cat <<SQL | "$R/bin/isql" -q -user SYSDBA 2>&1
set bail on;
set echo on;
connect '$W/r.fdb' user SYSDBA;
recreate view v_data as select 1 x from rdb\$database;
commit;
set list on;
select * from v_data;
create or alter view v_data as select 2 x from rdb\$database;
commit;
select * from v_data;
SQL
echo "isql rc=$?"
