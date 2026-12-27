#!/usr/bin/env bash
# Issue 5366 (CORE-5079): user attributes (first/middle/last name) limited to 32 OCTETS rather than characters.
# Log recorded: Fixed - a first name of 32 two-byte characters (64 octets) is stored.
# Expected: the reporter's three CREATE OR ALTER USER statements (31 chars, 32/33 octets) succeed; a first name of
# 32 x 'è' (64 octets) is stored with char_length 32, octet_length 64; a 33-character name is refused (truncation).
# Embedded. CREATE USER writes the security database, so it runs on a private FIREBIRD root in a temp dir
# (symlinks to the engine's plugins/intl/msg/tzdata, a copy of security6.fdb) - the engine root is not written.
set -u; R="${1:?engine root}"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
F=$W/fb; mkdir -p $F; for x in plugins intl firebird.msg tzdata plugins.conf fbtrace.conf; do ln -s "$R/$x" $F/$x; done
cp "$R/firebird.conf" $F/; cp "$R/security6.fdb" $F/
printf 'security.db = %s/security6.fdb\n{\n RemoteAccess = false\n}\n' $F > $F/databases.conf
export FIREBIRD=$F; unset FIREBIRD_BOOT_BUILD; export LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8
E32=$(python3 -c "print('è'*32)"); E33=$(python3 -c "print('è'*33)")
"$R/bin/isql" -q -user SYSDBA -ch utf8 2>&1 <<SQL
set names utf8;
create database '$W/t.fdb' user SYSDBA;
set list on;
set echo on;
create or alter user tmp\$c0856 password '123' firstname '....:....1....:....2....:....3è';
create or alter user tmp\$c0856 password '123' firstname '....:....1....:....2....:....3∑';
create or alter user tmp\$c0856 password '123' firstname '....:....1....:....2....:....3.è';
commit;
select char_length(sec\$first_name) cl, octet_length(sec\$first_name) ol from sec\$users where sec\$user_name = upper('tmp\$c0856');
create or alter user tmp\$c0856 password '123' firstname '$E32' middlename '$E32' lastname '$E32';
commit;
select char_length(sec\$first_name) cl_first, octet_length(sec\$first_name) ol_first,
       octet_length(sec\$middle_name) ol_middle, octet_length(sec\$last_name) ol_last,
       sec\$first_name = '$E32' as same_text from sec\$users where sec\$user_name = upper('tmp\$c0856');
create or alter user tmp\$c0856 password '123' firstname '$E33';
commit;
set echo off;
drop user tmp\$c0856;
commit;
SQL
