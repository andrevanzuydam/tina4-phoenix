#!/usr/bin/env bash
# #774 ALTER TABLE - DROP/ADD columns in a single statement.
# The 2003 report: after a restore the system generator for implicit domain names
# (RDB$FIELD_NAME) starts at 0, so ADD COL2 can reuse the RDB$n name that DROP COL1
# just freed, and the dependency check then fails. Run the statement on a database
# straight after backup/restore, and on the original as a control.
set -euo pipefail
FB_ROOT="${FB_ROOT:-$HOME/.local/firebird6/server}"
export FIREBIRD="$FB_ROOT"
WORK="$(cd "$(dirname "$0")/../.." && pwd)/work"; mkdir -p "$WORK"
AUTH=(-user SYSDBA -password masterkey)
ISQL=("$FB_ROOT/bin/isql" -q "${AUTH[@]}")
GBAK=("$FB_ROOT/bin/gbak" "${AUTH[@]}" -se localhost/3056:service_mgr)
SRC="$WORK/774_src.fdb"; DST="$WORK/774_restored.fdb"; FBK="$WORK/774.fbk"
rm -f "$SRC" "$DST" "$FBK"

echo "-- isql: $("$FB_ROOT/bin/isql" -z </dev/null 2>/dev/null | head -1 | sed 's/^ISQL Version: //'), $(uname -sm)"

"${ISQL[@]}" <<EOF
create database 'localhost/3056:$SRC';
create table t (col1 integer);
create table u (a integer, b integer, c integer);
commit;
quit;
EOF

"${GBAK[@]}" -b "$SRC" "$FBK"
"${GBAK[@]}" -c "$FBK" "$DST"

check() {  # $1 = label, $2 = database
  echo; echo "== $1"
  "${ISQL[@]}" -e "localhost/3056:$2" <<'EOF'
set list on;
select gen_id(system.rdb$field_name, 0) as field_name_generator from rdb$database;
select trim(rdb$field_name) as col, trim(rdb$field_source) as implicit_domain
  from rdb$relation_fields where rdb$relation_name = 'T';
alter table t drop col1, add col2 integer;
commit;
select trim(rdb$field_name) as col, trim(rdb$field_source) as implicit_domain
  from rdb$relation_fields where rdb$relation_name = 'T';
EOF
}

check "restored database (the reported case)" "$DST"
check "original database (control)" "$SRC"
rm -f "$SRC" "$DST" "$FBK"
