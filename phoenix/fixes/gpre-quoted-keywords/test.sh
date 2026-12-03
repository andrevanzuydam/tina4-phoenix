#!/usr/bin/env bash
# Tests for "Why gpre reads quoted words as keywords in dialect 3" (#791).
# Every case is an embedded-SQL C program: preprocessed with gpre, compiled with clang against
# the build's client library, run against a real database, and its output compared.
#
# Usage: test.sh <firebird-root> [db-server]
#   <firebird-root>  a built Firebird tree, e.g. <source>/gen/Release/firebird
#   [db-server]      where the test database lives, default localhost/3056 (the snapshot server)
# Exit code = number of failed cases.
set -uo pipefail

ROOT="$(cd "${1:?usage: test.sh <firebird-root> [db-server]}" && pwd)"
SERVER="${2:-localhost/3056}"
export FIREBIRD="$ROOT" ISC_USER=SYSDBA ISC_PASSWORD=masterkey   # local test credentials
GPRE="$ROOT/bin/gpre"; ISQL="$ROOT/bin/isql"
W="$(mktemp -d "${TMPDIR:-/tmp}/gpre791.XXXXXX")"
DB="$W/t791.fdb"
pass=0; fail=0; failed=()

echo "gpre:   $("$GPRE" -z 2>&1 | grep -m1 version)"
echo "server: $SERVER   work dir: $W"

"$ISQL" -q <<EOF >/dev/null
create database '$SERVER:$DB';
create table t (id integer, s varchar(20), "COUNT" integer, "DATE" integer, "ORDER" integer, "SELECT" integer);
insert into t values (1, 'x',        11, 12, 13, 14);
insert into t values (2, 'COUNT',    21, 22, 23, 24);
insert into t values (3, 'DATABASE', 31, 32, 33, 34);
commit;
EOF

# case <name> <dialect> <expected stdout> <body of main, C + EXEC SQL> [literal that must survive into the C]
case_() {
  local name="$1" dialect="$2" expect="$3" body="$4" literal="${5:-}" got err
  cat > "$W/$name.epp" <<EOF
#include <stdio.h>
#include <string.h>
EXEC SQL INCLUDE SQLCA;
EXEC SQL SET DATABASE DB = COMPILETIME '$SERVER:$DB';

static int bad(void)
{
	if (SQLCODE < 0) { printf("SQLCODE %ld\n", (long) SQLCODE); return 1; }
	return 0;
}

int main(void)
{
	long v = -1;
	const char* s = "";
	EXEC SQL CONNECT DB;
	if (bad()) return 2;
$body
	EXEC SQL DISCONNECT ALL;
	return 0;
}
EOF
  if ! err=$("$GPRE" -c -sql_dialect "$dialect" "$W/$name.epp" "$W/$name.c" 2>&1) || grep -q '(E)' <<<"$err"; then
    got="gpre: $(grep -m1 '(E)' <<<"$err" | sed 's/.*epp:[0-9]*: //')"
  elif [[ -n "$literal" ]] && ! grep -qF "$literal" "$W/$name.c"; then
    got="literal $literal missing from the generated C"
  elif ! err=$(clang -w -I"$ROOT/include" "$W/$name.c" -L"$ROOT/lib" -lfbclient -Wl,-rpath,"$ROOT" -o "$W/$name" 2>&1); then
    got="clang: $(grep -m1 "error" <<<"$err" | sed "s|.*/||")"
  else
    got=$("$W/$name" 2>&1 | tr '\n' ' ' | sed 's/ *$//')
  fi
  if [[ "$got" == "$expect" ]]; then
    printf 'PASS  %-30s %s\n' "$name" "$got"; pass=$((pass + 1))
  else
    printf 'FAIL  %-30s expected [%s] got [%s]\n' "$name" "$expect" "$got"; fail=$((fail + 1)); failed+=("$name")
  fi
}

echo; echo "== Fails today, passes after the fix (dialect 3) =="
for kw in DATABASE READY FINISH COMMIT ROLLBACK START_TRANSACTION STORE MODIFY BASED_ON EVENT_INIT; do
  case_ "cstring-$kw" 3 "$kw" "	s = \"$kw\";
	printf(\"%s\\n\", s);" "\"$kw\""
done
for col in COUNT DATE ORDER SELECT; do
  case "$col" in COUNT) want=11;; DATE) want=12;; ORDER) want=13;; SELECT) want=14;; esac
  case_ "quoted-column-$col" 3 "$want" "	EXEC SQL SELECT \"$col\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
done
case_ "string-literal-COUNT" 3 "2" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'COUNT';
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "string-literal-DATABASE" 3 "3" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'DATABASE';
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "quoted-alias-ORDER" 3 "3" "	EXEC SQL SELECT \"ORDER\".ID INTO :v FROM T \"ORDER\" WHERE \"ORDER\".ID = 3;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "quoted-cursor-COUNT" 3 "1 2" "	EXEC SQL DECLARE \"COUNT\" CURSOR FOR SELECT ID FROM T WHERE ID < 3 ORDER BY ID;
	EXEC SQL OPEN \"COUNT\";
	if (bad()) return 3;
	for (;;) {
		EXEC SQL FETCH \"COUNT\" INTO :v;
		if (SQLCODE == 100 || bad()) break;
		printf(\"%ld\\n\", v);
	}
	EXEC SQL CLOSE \"COUNT\";"

echo; echo "== Must not change =="
case_ "d1-cstring-DATABASE" 1 "DATABASE" "	s = \"DATABASE\";
	printf(\"%s\\n\", s);" "\"DATABASE\""
case_ "d1-dblquote-string" 1 "2" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = \"COUNT\";
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "d3-lowercase-cstring" 3 "database" "	s = \"database\";
	printf(\"%s\\n\", s);" "\"database\""
case_ "d3-unquoted-count-star" 3 "3" "	EXEC SQL SELECT COUNT(*) INTO :v FROM T;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "d3-plain-column" 3 "1" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'x';
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "d3-commit-statement" 3 "1" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'x';
	if (bad()) return 3;
	EXEC SQL COMMIT;
	if (bad()) return 4;
	printf(\"%ld\\n\", v);"

printf '\n%d passed, %d failed\n' "$pass" "$fail"
[[ $fail -eq 0 ]] || printf 'failed: %s\n' "${failed[*]}"
printf "drop database;\n" | "$ISQL" -q "$SERVER:$DB" >/dev/null 2>&1 || true
rm -rf "$W"
exit "$fail"
