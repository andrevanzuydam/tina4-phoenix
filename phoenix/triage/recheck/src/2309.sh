#!/usr/bin/env bash
# Issue 2309 (CORE1878) Problem at string_to_datetime [cvt.cpp].
# Our log: Bug 1 fixed in source (`*p != '\0'`); bug 2 is only a doc comment (`MM:DD[:YY` vs what's parsed). Close-out, from source.
# Expected: cvt.cpp trailing-trash loop tests `*p != '\0'`; the header comment still reads `MM:DD[:YY ...`.
#   Runtime: a date string ending in a NUL converts (NUL is skipped like a space), one ending in 'x' gives a conversion error.
set -u; R="${1:?engine root}"; SRC=/Users/mac/projects/phoenix-slots/m
export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
echo "-- source $(git -C $SRC log -1 --format=%h)"
grep -n "random trash" -A4 $SRC/src/common/cvt.cpp
grep -n "MM:DD\[\|DD\.MM\[" $SRC/src/common/cvt.cpp
echo "-- runtime"
cat <<SQL | "$R/bin/isql" -q -user SYSDBA 2>&1
create database '$W/t.fdb' user SYSDBA;
set list on;
select cast('2000-03-04' || ascii_char(0) as date) as d_trailing_nul from rdb\$database;
select cast('2000-03-04   ' as date) as d_trailing_spaces from rdb\$database;
select cast('2000-03-04 x' as date) as d_trailing_x from rdb\$database;
select cast('04.03:00' as date) as dd_mm_colon_yy from rdb\$database;
select cast('04.03.00' as date) as dd_mm_dot_yy from rdb\$database;
SQL
