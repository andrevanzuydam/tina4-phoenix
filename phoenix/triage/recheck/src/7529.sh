#!/usr/bin/env bash
# Issue 7529: an emoji as isql terminator does not work (interactive console, reporter on 4.0.1, en_US.UTF-8).
# Log recorded: piped to isql on master an emoji terminator works (set term 💢; then select 1 ...💢 runs);
# the interactive console was not tested.
# Here piped input only (no terminal), as before; interactive readline/console not tested.
# Expected: under en_US.UTF-8, SET TERM !! then SET TERM 💢!! then "select 1 ... 💢" and "show tables💢" run (rows shown,
# no CON> wait, rc 0).
set -u; R="${1:?engine root}"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD; export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
"$R/bin/isql" -q -user SYSDBA 2>&1 <<SQL
create database '$W/t.fdb' user SYSDBA;
create table t_emoji (x int);
commit;
set list on;
SET TERMINATOR !!;
SHOW TABLES!!
SET TERMINATOR 💢!!
SHOW TABLES💢
select 1 as one from rdb\$database💢
set term ;💢
select 2 as two from rdb\$database;
SQL
echo "isql rc=$?"
