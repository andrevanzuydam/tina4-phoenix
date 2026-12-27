#!/usr/bin/env bash
# Recheck close-list issues on one engine root, embedded, fresh database per issue.
# Usage: rerun.sh <engine root> <issue> ...   output: recheck/out/<issue>.out
# A plain <n>.sql in src/ runs through isql (its own CREATE DATABASE path is replaced by a fresh one).
# 2149 and 2472 add their backup/restore and extract steps; 4719 greps the source tree.
set -u; R="${1:?engine root}"; shift
H="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$H/out"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
SRC=/Users/mac/projects/phoenix-slots/m
for n in "$@"; do
  W=$(mktemp -d); DB=$W/t.fdb; O=$H/out/$n.out
  { echo "## $n on $("$R/bin/isql" -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //')"
  run_sql() { sed -E "s#'/tmp/[^']*\.fdb'#'$DB'#g" "$1" | { grep -qi "create database" "$1" || echo "create database '$DB' user SYSDBA default character set utf8;"; cat; } | "$R/bin/isql" -q -user SYSDBA 2>&1; }
  case $n in
    2149) run_sql "$H/src/2149.sql"
          echo "-- alter index t_v inactive, backup, restore"
          echo "alter index t_v inactive; commit;" | "$R/bin/isql" -q -user SYSDBA "$DB" 2>&1
          "$R/bin/gbak" -b -user SYSDBA "$DB" "$W/t.fbk" 2>&1; echo "gbak -b rc=$?"
          "$R/bin/gbak" -c -user SYSDBA "$W/t.fbk" "$W/r.fdb" 2>&1; echo "gbak -c rc=$?"
          printf "set list on;\nselect * from p;\nselect count(*) as procs from rdb\$procedures where rdb\$procedure_name = 'P' and rdb\$procedure_blr is not null;\nselect count(*) as trigs from rdb\$triggers where rdb\$trigger_name = 'T_BI' and rdb\$trigger_blr is not null;\n" | "$R/bin/isql" -q -user SYSDBA "$W/r.fdb" 2>&1 ;;
    2472) run_sql "$H/src/2472.sql"
          "$R/bin/isql" -x -user SYSDBA "$DB" > "$W/x.sql" 2>&1; echo "isql -x rc=$?"
          grep -n -iE "computed by" "$W/x.sql"
          { echo "create database '$W/x.fdb' user SYSDBA;"; cat "$W/x.sql"; } | "$R/bin/isql" -q -user SYSDBA 2>&1; echo "replay rc=$?"  # isql -x writes CREATE DATABASE as a comment
          printf "set list on;\nselect count(*) as computed_total from rdb\$relation_fields rf join rdb\$fields f on f.rdb\$field_name = rf.rdb\$field_source where rf.rdb\$relation_name = 'ORDERS' and rf.rdb\$field_name = 'TOTAL' and f.rdb\$computed_source is not null;\n" | "$R/bin/isql" -q -user SYSDBA "$W/x.fdb" 2>&1 ;;
    4719) echo "-- source tree $(git -C $SRC log -1 --format=%h)"; grep -rniE "supress|priviledge" $SRC/src | head -5; echo "matches: $(grep -rniE 'supress|priviledge' $SRC/src | wc -l | tr -d ' ')" ;;
    *) if [ -f "$H/src/$n.sql" ]; then run_sql "$H/src/$n.sql"; else echo "no script"; fi ;;
  esac; } > "$O" 2>&1
  rm -rf "$W"
done
