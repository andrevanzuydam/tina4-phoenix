#!/usr/bin/env bash
# #791 GPRE bug with dialect 3 database.
# With -sql_dialect 3, gpre reads a double-quoted C string as a delimited SQL
# identifier even outside EXEC SQL. If the string is one of gpre's own statement
# keywords in upper case, preprocessing fails. Each case below is a one-line C
# function comparing against that string; dialect 1 is the control.
set -uo pipefail
FB_ROOT="${FB_ROOT:-$HOME/.local/firebird6/server}"
export FIREBIRD="$FB_ROOT" ISC_USER=SYSDBA ISC_PASSWORD=masterkey
WORK="$(cd "$(dirname "$0")/../.." && pwd)/work"; mkdir -p "$WORK"
DB="$WORK/791.fdb"; rm -f "$DB"

echo "-- isql: $("$FB_ROOT/bin/isql" -z </dev/null 2>/dev/null | head -1 | sed 's/^ISQL Version: //'), $(uname -sm)"
printf "create database 'localhost/3056:%s';\nquit;\n" "$DB" | "$FB_ROOT/bin/isql" -q

echo; echo "Source for each case (STRING replaced):"
cat <<'EOF'
    #include <string.h>
    EXEC SQL INCLUDE SQLCA;
    EXEC SQL SET DATABASE DB = COMPILETIME 'localhost/3056:<db>';
    int f(const char* s) { return strcmp(s, "STRING") == 0; }
    int main(void) { return f("y"); }
EOF
echo
printf "%-20s %-12s %s\n" "C string" "dialect 1" "dialect 3"
for kw in DATABASE database READY FINISH COMMIT ROLLBACK START_TRANSACTION STORE MODIFY BASED_ON EVENT_INIT SELECT hello; do
  printf '#include <string.h>\nEXEC SQL INCLUDE SQLCA;\nEXEC SQL SET DATABASE DB = COMPILETIME '"'"'localhost/3056:%s'"'"';\nint f(const char* s) { return strcmp(s, "%s") == 0; }\nint main(void) { return f("y"); }\n' "$DB" "$kw" > "$WORK/791.epp"
  res=()
  for d in 1 3; do
    err=$("$FB_ROOT/bin/gpre" -c -sql_dialect $d "$WORK/791.epp" "$WORK/791.c" 2>&1 | grep -E '\(E\)' | head -1 | sed 's/.*epp:[0-9]*: //')
    res+=("${err:-OK}")
  done
  printf "%-20s %-12s %s\n" "\"$kw\"" "${res[0]}" "${res[1]}"
done
rm -f "$DB" "$WORK/791.epp" "$WORK/791.c"
