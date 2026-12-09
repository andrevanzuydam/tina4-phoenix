#!/usr/bin/env bash
# run2.sh <root> <script> <dialect> <conn charset>
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2")
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "set sql dialect %s;\ncreate database '%s/t.fdb' user sysdba;\ncommit;\n" "$3" "$T" | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -sql_dialect "$3" -ch "$4" -user sysdba "$T/t.fdb" -i "$S" 2>&1
