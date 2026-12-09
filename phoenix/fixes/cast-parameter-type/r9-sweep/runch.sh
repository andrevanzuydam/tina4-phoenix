#!/usr/bin/env bash
# runch.sh <engine root> <script> <db charset> <connection charset> [dialect]
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CS=${3:-NONE}; CH=${4:-NONE}; D=${5:-3}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "create database '%s/t.fdb' user sysdba default character set %s;\ncommit;\n" "$T" "$CS" | "$R/bin/isql" -q -sqldialect "$D" >/dev/null
"$R/bin/isql" -q -e -m -sqldialect "$D" -ch "$CH" -user sysdba "$T/t.fdb" -i "$S" 2>&1
