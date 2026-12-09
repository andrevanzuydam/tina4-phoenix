#!/usr/bin/env bash
# run-ch.sh <root> <script> <db charset> <connection charset> [dialect]
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CS=${3:-NONE}; CH=${4:-NONE}; D=${5:-3}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "set sql dialect %s;\ncreate database '%s/t.fdb' user sysdba default character set %s;\ncommit;\n" "$D" "$T" "$CS" \
  | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -user sysdba -ch "$CH" -sql_dialect "$D" "$T/t.fdb" -i "$S" 2>&1
