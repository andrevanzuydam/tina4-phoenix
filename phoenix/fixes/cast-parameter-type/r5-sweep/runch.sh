#!/usr/bin/env bash
# like run.sh but: $3 = db default charset, $4 = connection charset (isql -ch), $5 = dialect
set -euo pipefail
unset FIREBIRD_BOOT_BUILD
R=$(cd "$1" && pwd); S=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); CS=${3:-NONE}; CH=${4:-NONE}; DI=${5:-3}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
export FIREBIRD="$R"
printf "set sql dialect %s;\ncreate database '%s/t.fdb' user sysdba default character set %s;\ncommit;\n" "$DI" "$T" "$CS" \
  | "$R/bin/isql" -q >/dev/null
"$R/bin/isql" -q -e -m -sql_dialect $DI -ch $CH -user sysdba "$T/t.fdb" -i "$S" 2>&1
