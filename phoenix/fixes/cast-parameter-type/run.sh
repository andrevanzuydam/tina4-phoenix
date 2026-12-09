#!/usr/bin/env bash
# Run an isql script against a fresh dialect 3 database on a built Firebird tree's
# embedded engine, echoing each statement (-e) so outputs can be compared line by line.
#   run.sh <firebird root> <script.sql> [charset]
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CS=${3:-NONE}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "create database '%s/t.fdb' user sysdba default character set %s;\ncommit;\n" "$T" "$CS" \
  | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -user sysdba "$T/t.fdb" -i "$S" 2>&1
