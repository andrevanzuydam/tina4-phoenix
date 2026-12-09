#!/bin/bash
# run each statement of /work/cpt-dbg-aborts.txt alone (planonly) on debug tree $1; print abort or ok
R=/work/$1/gen/Debug/firebird
unset FIREBIRD_BOOT_BUILD; export FIREBIRD=$R
while IFS= read -r st; do
  rm -f /tmp/each.fdb
  { echo "create database '/tmp/each.fdb' user SYSDBA;"
    echo "create table t (id integer, bi bigint, n numeric(10,2), d double precision, v varchar(20), dt date, ts timestamp, b blob sub_type text, bo boolean); commit;"
    echo "set planonly;"; echo "$st"; } | $R/bin/isql -q -user SYSDBA > /tmp/each.out 2>&1; rc=$?
  echo "$1 exit $rc :: $st"
done < /work/cpt-dbg-aborts.txt
