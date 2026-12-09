#!/usr/bin/env bash
# run2.sh <root> <script> <conn charset> <dialect>: like run.sh but with a connection charset and dialect
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CH=$3; DI=$4
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "set sql dialect %s;\ncreate database '%s/t.fdb' user sysdba default character set utf8;\ncommit;\n" "$DI" "$T" | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -ch "$CH" -sql_dialect "$DI" -user sysdba "$T/t.fdb" -i "$S" 2>&1
