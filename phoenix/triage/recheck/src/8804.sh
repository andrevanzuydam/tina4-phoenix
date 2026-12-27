#!/usr/bin/env bash
# Issue 8804: a non-privileged user can DROP FILTER when the DROP follows a failing ALTER FUNCTION in the same SET TERM block (5.0.3).
# Our log: Not on 6.0 - through SuperServer 36fcb9c344, user U8804 runs the block: ALTER FUNCTION fails, then DROP FILTER is refused
#   ("no permission for DROP access to FILTER"); RDB$FILTERS still has the filter. 5.0 unverified.
# Expected now (embedded, user name U8804 given to the embedded engine, no grants): plain DROP FILTER refused; in the PoC block
#   ALTER FUNCTION fails with "Function ... not found" and DROP FILTER is refused with the permission error; count stays 1.
R="${1:?engine root}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
W=$(mktemp -d); DB=$W/t.fdb; I="$R/bin/isql"
echo "## 8804 on $("$I" -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //')"
echo "-- SYSDBA: create db, declare filter"
printf "create database '%s' user SYSDBA;\nDECLARE FILTER filter1 INPUT_TYPE BINARY OUTPUT_TYPE TEXT ENTRY_POINT 'blr2asc' MODULE_NAME 'myfilterlib';\ncommit;\nSELECT count(*) as filters FROM RDB\$FILTERS;\n" "$DB" | "$I" -q 2>&1
echo "-- U8804: who am I, plain DROP FILTER"
printf "select current_user as me, current_role as role from rdb\$database;\nDROP FILTER filter1;\n" | "$I" -q -user U8804 "$DB" 2>&1
echo "-- SYSDBA: count"
echo 'SELECT count(*) as filters FROM RDB$FILTERS;' | "$I" -q -user SYSDBA "$DB" 2>&1
echo "-- U8804: PoC block"
printf 'SET TERM ^ ;\nALTER FUNCTION no_existing_func ()\n  RETURNS INTEGER AS BEGIN RETURN 1; END ^\nDROP FILTER filter1 ^\nSET TERM ; ^\ncommit;\n' | "$I" -q -user U8804 "$DB" 2>&1
echo "-- SYSDBA: count after PoC"
echo 'SELECT count(*) as filters FROM RDB$FILTERS;' | "$I" -q -user SYSDBA "$DB" 2>&1
rm -rf "$W"
