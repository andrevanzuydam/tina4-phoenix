#!/usr/bin/env bash
# Run each case script embedded, in a fresh folder, on the given engine roots. Usage: run-cases.sh <engine>...
set -u
HERE="$(cd "$(dirname "$0")" && pwd)"
for E in "$@"; do
  R=~/projects/phoenix-engines/$E
  for f in "$HERE"/cases/*.sql "$HERE"/c1-nontext-target.sql; do
    W=$(mktemp -d /tmp/rc.XXXXXX)
    echo "##### $E $(basename "$f")"
    if [[ $(basename "$f") == c1-* ]]; then { echo "create database '$W/r.fdb' default character set utf8; set list on; set bail off;"; cat "$f"; } > "$W/s.sql"; else cp "$f" "$W/s.sql"; fi
    (cd "$W" && env -u FIREBIRD_BOOT_BUILD FIREBIRD="$R" ISC_USER=SYSDBA "$R/bin/isql" -q -i s.sql 2>&1 | grep -v '^$') || true
    rm -rf "$W"
  done
done
