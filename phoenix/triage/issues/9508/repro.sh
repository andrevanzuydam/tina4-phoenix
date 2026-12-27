#!/usr/bin/env bash
# issue 9508: ALTER INDEX ... SET TABLESPACE, then validation and an INSERT, each step in its own attachment (embedded).
# Usage: repro.sh <engine root> [two]   ("two" adds the second index T_ID, as the issue's two_indices variant)
R="${1:?engine root}"; W=$(mktemp -d); export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
I() { "$R/bin/isql" -q -user SYSDBA "$W/r.fdb" 2>&1; }
V() { echo "-- gfix -v -full:"; "$R/bin/gfix" -v -full -user SYSDBA "$W/r.fdb" 2>&1 | sed 's/^/   /'; echo "-- gstat -i (T_B):"; "$R/bin/gstat" -i -user SYSDBA "$W/r.fdb" 2>&1 | grep -iE -A3 "Index \"?(PUBLIC\"\.\")?T_B" | sed 's/^/   /'; }
"$R/bin/isql" -q -user SYSDBA <<SQL 2>&1
create database '$W/r.fdb' page_size 16384;
create table t (id integer, b integer);
commit;
set term ^;
execute block as declare i integer = 0; begin while (i < 2000) do begin insert into t values (:i, mod(:i, 40)); i = i + 1; end end^
set term ;^
commit;
create index t_b on t (b);
$( [[ "${2:-}" == two ]] && echo "create index t_id on t (id);" )
commit;
create tablespace ts1 file '$W/r.ts1';
commit;
SQL
echo "== step 2: alter index t_b set tablespace to ts1"
echo "alter index t_b set tablespace to ts1; commit;" | I
echo "== step 3: check"; V
echo "== step 4: insert in a new attachment"
printf "insert into t values (-1, 3); commit;\nset list on;\nselect trim(rdb\$index_name) idx, trim(rdb\$tablespace_name) ts from rdb\$indices where rdb\$index_name = 'T_B';\nselect count(*) by_natural from t where b + 0 = 3;\nset plan on;\nselect count(*) by_index from t where b = 3;\n" | I
echo "== step 5: check"; V
rm -rf "$W"
