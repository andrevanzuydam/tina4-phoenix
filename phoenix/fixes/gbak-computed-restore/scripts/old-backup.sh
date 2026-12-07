#!/bin/bash
# mk.sh <tag> - inside a firebirdsql/firebird image: create big+mix db, back it up, restore with the same version
t=$1; B=/opt/firebird/bin; cd /w
echo "create database '/w/a$t.fdb' user SYSDBA;" | $B/isql -q -user SYSDBA
$B/isql -q -user SYSDBA /w/a$t.fdb -i big.sql | tail -3
$B/isql -q -user SYSDBA /w/a$t.fdb -i mix.sql
$B/gbak -b -user SYSDBA /w/a$t.fdb /w/old$t.fbk; echo "backup $t exit $?"
$B/gbak -rep -user SYSDBA /w/old$t.fbk /w/r$t.fdb; echo "same-version restore $t exit $?"
chmod 666 /w/*
