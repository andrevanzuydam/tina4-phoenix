#!/usr/bin/env bash
# issue 9428: negative zero literals with k decimal places, embedded isql of one engine root.
# Usage: sweep.sh <engine root>
R="${1:?engine root}"; W=$(mktemp -d); export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
for k in 20 28 29 30 41; do
  q="-0.$(printf '%0*d' $k 0)"; rm -f "$W/a.fdb"
  printf "create database '%s' user SYSDBA;\nset list on;\nset sqlda_display on;\nselect %s as x from rdb\$database;\n" "$W/a.fdb" "$q" > "$W/in.sql"
  "$R/bin/isql" -q -user SYSDBA -i "$W/in.sql" > "$W/out.txt" 2>&1; rc=$?
  echo "places=$k isql rc=$rc $(grep -E "sqltype|^X" "$W/out.txt" | tr -s ' \n' ' ')"
done
q="0.$(printf '%0*d' 41 0)"; rm -f "$W/a.fdb"
echo "no minus, 41 places: $(printf "create database '%s' user SYSDBA;\nset list on;\nselect %s as x from rdb\$database;\n" "$W/a.fdb" "$q" | "$R/bin/isql" -q -user SYSDBA 2>&1 | tr -s ' \n' ' ')"
rm -rf "$W"
