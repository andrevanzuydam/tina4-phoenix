#!/usr/bin/env bash
# Issue 6645 (CORE-6407): gbak -se service_mgr fails ("multiple sources or destinations specified") on paths with spaces/accents.
# Log recorded: Fixed (dup of CORE-6392, fixed 3.0.7): on master backup and restore through service_mgr to
# '.../sp ace é/bk é.fbk' both exit 0 under a UTF-8 locale; under the C locale non-ASCII names are refused (#5682 behaviour).
# Here embedded service manager (-se service_mgr, no server).
# Expected: under en_US.UTF-8 gbak -b -se and gbak -c -se both rc=0 and the restored db opens; also rc=0 for a
# spaces-only (ASCII) path under the C locale.
set -u; R="${1:?engine root}"; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
D="$W/sp ace é"; mkdir -p "$D" "$W/Data Expert"
run() { # $1 dir, $2 db name, $3 fbk name
  echo "create database '$1/$2' user SYSDBA; create table t(x int); insert into t values (42); commit;" | "$R/bin/isql" -q -user SYSDBA 2>&1
  "$R/bin/gbak" -b -user SYSDBA -se service_mgr "$1/$2" "$1/$3" 2>&1; echo "gbak -b -se rc=$?"
  "$R/bin/gbak" -c -user SYSDBA -se service_mgr "$1/$3" "$1/r $2" 2>&1; echo "gbak -c -se rc=$?"
  echo "set list on; select x from t;" | "$R/bin/isql" -q -user SYSDBA "$1/r $2" 2>&1
}
echo "== en_US.UTF-8, '$(basename "$D")/bk é.fbk'"; LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 run "$D" "db é.fdb" "bk é.fbk"
echo "== C locale, 'Data Expert/Backup.fbk' (reporter's ASCII shape)"; LANG=C LC_ALL=C run "$W/Data Expert" "DATA.FDB" "Backup.fbk"
