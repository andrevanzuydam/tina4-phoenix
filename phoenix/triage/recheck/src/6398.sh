#!/usr/bin/env bash
# Issue 6398 (CORE6149) isql -x writes a computed column before a column it reads.
# Our log: Fixed - placeholders first, expressions at the end; the replay works.
# pavel-zotov's script: computed DOCKIND moved to position 4 (before OPERTYPE it reads), then isql -x and replay.
# Expected: the extract has DOCKIND ... COMPUTED BY (NULL) placeholder in CREATE TABLE and the real expression in an
#   ALTER TABLE ... ALTER DOCKIND ... COMPUTED BY at the end; the replay into a new database runs without
#   "Column unknown"; the replayed DOCKIND evaluates (decode(...)) correctly.
set -u; R="${1:?engine root}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cat <<SQL | "$R/bin/isql" -q -user SYSDBA 2>&1
create database '$W/t.fdb' user SYSDBA;
create table test(
    id_operation integer not null ,
    name_operation varchar(40) not null ,
    doctype integer,
    opertype integer not null ,
    operkind integer not null ,
    dockind computed by (decode(doctype, -1, 1 - opertype, doctype))
);
commit;
alter table test alter column DOCKIND position 4;
commit;
SQL
"$R/bin/isql" -x -user SYSDBA "$W/t.fdb" > "$W/x.sql" 2>&1; echo "isql -x rc=$?"
echo "-- extract lines for TEST:"; grep -n -iE "CREATE TABLE|DOCKIND|OPERTYPE|Computed fields|ALTER TABLE" "$W/x.sql"
{ echo "create database '$W/x.fdb' user SYSDBA;"; cat "$W/x.sql"; } | "$R/bin/isql" -q -user SYSDBA 2>&1; echo "replay rc=$?"
printf "insert into test values (1, 'a', -1, 5, 0);\ninsert into test values (2, 'b', 3, 5, 0);\nset list on;\nselect id_operation, dockind from test order by 1;\nselect rdb\$field_name, rdb\$field_position from rdb\$relation_fields where rdb\$relation_name = 'TEST' order by rdb\$field_position;\n" | "$R/bin/isql" -q -user SYSDBA "$W/x.fdb" 2>&1
