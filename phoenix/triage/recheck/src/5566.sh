#!/usr/bin/env bash
# Issue 5566 (CORE-5288): CAST of DOUBLE/FLOAT/NUMERIC to VARCHAR follows the OS locale (comma) on 3.0.
# Log recorded: Fixed - under es_ES.UTF-8 DOUBLE, FLOAT and NUMERIC all cast with a dot.
# Expected: under es_ES.UTF-8 and es_AR.UTF-8 (LANG and LC_ALL) all three casts use a dot: 100.234 / 100.234 / 100.2340,
# and the round-trip CAST(CAST(CAST(100234 AS DOUBLE) AS VARCHAR) AS DOUBLE) gives 100234 with no conversion error.
set -u; R="${1:?engine root}"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
for L in es_ES.UTF-8 es_AR.UTF-8; do
  echo "== LANG=LC_ALL=$L"
  LANG=$L LC_ALL=$L "$R/bin/isql" -q -user SYSDBA 2>&1 <<SQL
create database '$W/t-$L.fdb' user SYSDBA;
set list on;
SELECT CAST (CAST (100.234 AS DOUBLE PRECISION) AS VARCHAR (100)) c_double,
       CAST (CAST (100.234 AS FLOAT) AS VARCHAR (100)) c_float,
       CAST (CAST (100.234 AS NUMERIC (18,4)) AS VARCHAR (100)) c_numeric
FROM RDB\$DATABASE;
SELECT CAST (CAST (CAST (100234 AS DOUBLE PRECISION) AS VARCHAR (100)) AS DOUBLE PRECISION) roundtrip FROM RDB\$DATABASE;
SQL
done
