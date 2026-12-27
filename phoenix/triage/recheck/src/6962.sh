#!/usr/bin/env bash
# Issue 6962: view column of concatenated literals 'ab '||' ab '||' abcd' gets VARCHAR(2) instead of VARCHAR(12).
# Our log: Fixed - 'ab '||' ab '||' abcd' is VARCHAR(12) in NONE and UTF8 databases.
# Expected now: SHOW VIEW gives RENT VARCHAR(12) in both a NONE and a UTF8 database (connection charset UTF8, as the report),
#   RDB$FIELD_LENGTH 12 (NONE) / 48 (UTF8, 4 bytes a char), sqlda length matching.
R="${1:?engine root}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
W=$(mktemp -d)
echo "## 6962 on $("$R/bin/isql" -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //')"
for cs in NONE UTF8; do
  echo "-- database default character set $cs, set names UTF8"
  "$R/bin/isql" -q -user SYSDBA <<SQL 2>&1
set names UTF8;
create database '$W/$cs.fdb' user SYSDBA default character set $cs;
CREATE OR ALTER VIEW VW_TB3(RENT) AS select 'ab '||' ab '||' abcd' from RDB\$DATABASE;
commit;
show view VW_TB3;
set list on;
select f.rdb\$field_length len, f.rdb\$character_length chars from rdb\$relation_fields rf join rdb\$fields f on f.rdb\$field_name = rf.rdb\$field_source where rf.rdb\$relation_name = 'VW_TB3';
set list off;
set sqlda_display on;
set planonly on;
select rent from vw_tb3;
SQL
done
rm -rf "$W"
