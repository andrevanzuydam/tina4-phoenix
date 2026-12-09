#!/usr/bin/env bash
# run2.sh <engine root> <script> <db charset> <attachment charset> <dialect>
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CS=${3:-NONE}; CH=${4:-NONE}; DL=${5:-3}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "set sql dialect %s;\ncreate database '%s/t.fdb' user sysdba default character set %s;\ncommit;\n" "$DL" "$T" "$CS" \
  | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -sql_dialect "$DL" -ch "$CH" -user sysdba "$T/t.fdb" -i "$S" 2>&1
