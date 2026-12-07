#!/usr/bin/env bash
# run.sh <bin-dir> <work-dir> <script.sql>  - create db, run script, gbak -b, gbak -c, select from restored
B=$1; W=$2; S=$3; rm -f $W/a.fdb $W/a.fbk $W/r.fdb
echo "create database '$W/a.fdb' user SYSDBA;" | $B/isql -q -user SYSDBA
$B/isql -q -user SYSDBA $W/a.fdb -i $S 2>&1
$B/gbak -b -user SYSDBA $W/a.fdb $W/a.fbk; echo "backup exit $?"
$B/gbak -c -user SYSDBA $W/a.fbk $W/r.fdb 2>&1; echo "restore exit $?"
[ -f $W/r.fdb ] && echo "set list on; select count(*) restored_rows from table1;" | $B/isql -q -user SYSDBA $W/r.fdb 2>&1
rm -f $W/a.fdb $W/a.fbk $W/r.fdb
