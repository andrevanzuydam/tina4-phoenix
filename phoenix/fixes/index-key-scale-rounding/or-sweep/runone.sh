#!/bin/bash
# runone.sh <engine root> <sql> <out> <dbname>
R=$1; W=${W:-$(mktemp -d)}
rm -f $W/$4.fdb
{ echo "create database '$W/$4.fdb';"; cat $2; echo "quit;"; } > $W/$4.run.sql
env -u FIREBIRD_BOOT_BUILD FIREBIRD=$R ISC_USER=SYSDBA timeout 900 $R/bin/isql -q -m -i $W/$4.run.sql > $3 2>&1 < /dev/null
