#!/bin/bash
# Debug build: a failing CREATE GLOBAL TEMPORARY TABLE ... AS SELECT ... WITH DATA ON COMMIT
# PRESERVE ROWS. Embedded.   repro.sh <debug engine root>
# Expected: the statement fails with a division by zero and the engine carries on.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/lttassert-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
: > $R/firebird.log
echo "create database '$DB'; commit;" | $R/bin/isql -q
echo "create global temporary table g as select 1/0 as x from rdb\$database with data on commit preserve rows;" | $R/bin/isql -q $DB 2>&1 | head -4; echo " isql exit code: ${PIPESTATUS[1]}"
grep -i "assert" $R/firebird.log | head -2
