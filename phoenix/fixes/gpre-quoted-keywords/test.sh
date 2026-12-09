#!/usr/bin/env bash
# Tests for "Why gpre reads quoted words as keywords in dialect 3" (#791).
# Every case is an embedded-SQL C program: preprocessed with gpre, compiled with a C compiler against
# the build's client library, run against a real database, and its output compared.
#
# Usage: test.sh <firebird-root> [db-server]
#   <firebird-root>  a built Firebird tree, e.g. <source>/gen/Release/firebird
#   [db-server]      where the test database lives, default localhost/3056 (a local test server);
#                    "embedded" opens it in-process instead, no server needed
# CC picks the C compiler (default cc). KEEP=<dir> keeps each case's .epp and generated .c there,
# with the work directory written as @W@ so two runs can be diffed. Exit code = number of failed cases.
set -uo pipefail

ROOT="$(cd "${1:?usage: test.sh <firebird-root> [db-server]}" && pwd)"
SERVER="${2:-localhost/3056}"
export FIREBIRD="$ROOT" ISC_USER=SYSDBA ISC_PASSWORD=masterkey   # local test credentials
GPRE="$ROOT/bin/gpre"; ISQL="$ROOT/bin/isql"
W="$(mktemp -d "${TMPDIR:-/tmp}/gpre791.XXXXXX")"
DB="$W/t791.fdb"
if [[ "$SERVER" == embedded ]]; then DBSPEC="$DB"; else DBSPEC="$SERVER:$DB"; fi
pass=0; fail=0; failed=(); known=0; KNOWN=""

echo "gpre:   $("$GPRE" -z 2>&1 | grep -m1 version)"
echo "server: $SERVER   work dir: $W"

"$ISQL" -q <<EOF >/dev/null
create database '$DBSPEC';
create table t (id integer, s varchar(20), "COUNT" integer, "DATE" integer, "ORDER" integer, "SELECT" integer);
create table w (id integer, s varchar(20));
create table "ORDER" (id integer);
insert into t values (1, 'x',        11, 12, 13, 14);
insert into t values (2, 'COUNT',    21, 22, 23, 24);
insert into t values (3, 'DATABASE', 31, 32, 33, 34);
insert into w values (1, 'USER');
insert into w values (2, 'NULL');
insert into w values (3, 'DATE');
insert into w values (4, 'TIME');
insert into w values (5, 'TIMESTAMP');
insert into w values (6, 'X');
insert into "ORDER" values (7);
create generator "COUNT";
set term ^;
create procedure "SUM" returns (r integer) as begin r = 42; suspend; end^
set term ;^
commit;
EOF

# case <name> <dialect> <expected stdout> <body of main, C + EXEC SQL> [text that must be in the generated C]
# <dialect> 1, 2 or 3 is passed as -sql_dialect; "db" passes nothing, so gpre takes the database's dialect.
# PRE=<C at file scope> before the call puts code above main().
# GPRE_ONLY=1 stops after gpre and the generated-C check and reports "preprocessed".
PRE=""; GPRE_ONLY=""
case_() {
  local name="$1" dialect="$2" expect="$3" body="$4" literal="${5:-}" got err
  cat > "$W/$name.epp" <<EOF
#include <stdio.h>
#include <string.h>
EXEC SQL INCLUDE SQLCA;
EXEC SQL SET DATABASE DB = COMPILETIME '$DBSPEC';
$PRE

static int bad(void)
{
	if (SQLCODE < 0) { printf("SQLCODE %ld\n", (long) SQLCODE); return 1; }
	return 0;
}

int main(void)
{
	long v = -1;
	const char* s = "";
	char buf[32] = "";
	short ind = 0;
	EXEC SQL CONNECT DB;
	if (bad()) return 2;
$body
	EXEC SQL DISCONNECT ALL;
	return 0;
}
EOF
  local dflag=(-sql_dialect "$dialect"); [[ "$dialect" == db ]] && dflag=()
  if ! err=$("$GPRE" -c ${dflag[@]+"${dflag[@]}"} "$W/$name.epp" "$W/$name.c" 2>&1) || grep -q '(E)' <<<"$err"; then
    got="gpre: $(grep -m1 '(E)' <<<"$err" | sed 's/.*epp:[0-9]*: //')"
  elif [[ -n "$literal" ]] && ! grep -qF -- "$literal" "$W/$name.c"; then
    got="$literal missing from the generated C"
  elif [[ -n "$GPRE_ONLY" ]]; then
    got="preprocessed"
  elif ! err=$("${CC:-cc}" -w -I"$ROOT/include" "$W/$name.c" -L"$ROOT/lib" -lfbclient -Wl,-rpath,"$ROOT" -Wl,-rpath,"$ROOT/lib" -o "$W/$name" 2>&1); then
    got="cc: $(grep -m1 "error" <<<"$err" | sed "s|.*/||")"
  else
    got=$("$W/$name" 2>&1 | tr '\n' ' ' | sed 's/ *$//')
  fi
  if [[ "$got" == "$expect" ]]; then
    printf 'PASS  %-30s %s\n' "$name" "$got"; pass=$((pass + 1))
  elif [[ -n "$KNOWN" ]]; then
    printf 'KNOWN %-30s expected [%s] got [%s]\n' "$name" "$expect" "$got"; known=$((known + 1))
  else
    printf 'FAIL  %-30s expected [%s] got [%s]\n' "$name" "$expect" "$got"; fail=$((fail + 1)); failed+=("$name")
  fi
}

# Reads a VARCHAR back through an indicator, so a NULL shows as "null".
readback() { printf '%s' "	EXEC SQL SELECT S INTO :buf :ind FROM W WHERE ID = $1;
	if (bad()) return 3;
	printf(\"%s\\n\", ind < 0 ? \"null\" : buf);"; }
# One W row by its string, printed as its ID.
lookup() { printf '%s' "	EXEC SQL SELECT ID INTO :v FROM W WHERE S = '$1' AND ID < 10;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"; }
# GDML: the same lookup through FOR ... END_FOR.
gdml_lookup() { printf '%s' "	START_TRANSACTION;
	FOR X IN W WITH X.S = '$1'
		printf(\"%ld\\n\", (long) X.ID);
	END_FOR;
	COMMIT;"; }

echo; echo "== Fails today, passes after the fix (dialect 3) =="
echo "-- a C string that spells a gpre keyword"
for kw in DATABASE READY FINISH COMMIT ROLLBACK START_TRANSACTION STORE MODIFY BASED_ON EVENT_INIT; do
  case_ "cstring-$kw" 3 "$kw" "	s = \"$kw\";
	printf(\"%s\\n\", s);" "\"$kw\""
done
echo "-- a C char literal at file scope"
PRE="static const char open_br = '{';
static long first_id(void)
{
	long id = -1;
	EXEC SQL SELECT ID INTO :id FROM T WHERE ID = 1;
	return id;
}"
case_ "cchar-brace" 3 "{ 1" "	printf(\"%c %ld\\n\", open_br, first_id());"
PRE=""
echo "-- a quoted column or alias that spells a keyword"
for col in COUNT SELECT; do
  case "$col" in COUNT) want=11;; SELECT) want=14;; esac
  case_ "quoted-column-$col" 3 "$want" "	EXEC SQL SELECT \"$col\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
done
case_ "quoted-alias-join-MAX-MIN" 3 "1" "	EXEC SQL SELECT \"MAX\".ID INTO :v FROM T \"MAX\" JOIN T \"MIN\" ON \"MIN\".ID = \"MAX\".ID WHERE \"MIN\".ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "quoted-alias-ORDER" 3 "3" "	EXEC SQL SELECT \"ORDER\".ID INTO :v FROM T \"ORDER\" WHERE \"ORDER\".ID = 3;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
echo "-- a string literal that spells a keyword: rejected today"
case_ "string-literal-COUNT" 3 "2" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'COUNT';
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
for lit in DATE TIME TIMESTAMP; do
  case "$lit" in DATE) want=3;; TIME) want=4;; TIMESTAMP) want=5;; esac
  case_ "string-literal-$lit" 3 "$want" "$(lookup $lit)"
  case_ "gdml-literal-$lit" 3 "$want" "$(gdml_lookup $lit)"
done
id=20
for lit in VALUE COUNT MAX SELECT; do
  case_ "insert-literal-$lit" 3 "$lit" "	EXEC SQL INSERT INTO W (ID, S) VALUES ($id, '$lit');
	if (bad()) return 4;
$(readback $id)"
  id=$((id + 1))
done
echo "-- a string literal that spells a keyword: accepted today, but the wrong value stored or compared"
case_ "insert-literal-NULL" 3 "NULL" "	EXEC SQL INSERT INTO W (ID, S) VALUES (10, 'NULL');
	if (bad()) return 4;
$(readback 10)"
case_ "insert-literal-USER" 3 "USER" "	EXEC SQL INSERT INTO W (ID, S) VALUES (11, 'USER');
	if (bad()) return 4;
$(readback 11)"
case_ "string-literal-USER" 3 "1" "$(lookup USER)"
case_ "in-list-literals" 3 "1" "	EXEC SQL SELECT ID INTO :v FROM W WHERE S IN ('USER', 'COUNT', 'SELECT') AND ID < 10;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "introducer-literal-USER" 3 "1" "	EXEC SQL SELECT ID INTO :v FROM W WHERE S = _ASCII 'USER' AND ID < 10;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "case-literals" 3 "END" "	EXEC SQL SELECT CASE WHEN S = 'USER' THEN 'END' ELSE 'CASE' END INTO :buf FROM W WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%s\\n\", buf);"
case_ "update-literal-USER" 3 "USER" "	EXEC SQL INSERT INTO W (ID, S) VALUES (13, 'x');
	EXEC SQL UPDATE W SET S = 'USER' WHERE ID = 13;
	if (bad()) return 4;
$(readback 13)"
# gpre's DDL output no longer compiles against Firebird 6 headers (isc_dyn_version_1), so this
# one only reads the default gpre compiled: master writes blr_user_name.
GPRE_ONLY=1
case_ "ddl-default-USER" 3 "preprocessed" "	EXEC SQL CREATE TABLE D_USER (ID INTEGER, S VARCHAR(20) DEFAULT 'USER');" "blr_literal, blr_text, 4,0, 'U','S','E','R'"
GPRE_ONLY=""
case_ "quoted-alias-subquery-MAX" 3 "1" "	EXEC SQL SELECT ID INTO :v FROM T WHERE ID = 1 AND EXISTS (SELECT \"MAX\".ID FROM W \"MAX\" WHERE \"MAX\".ID = 1);
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "order-by-quoted-COUNT" 3 "1" "	EXEC SQL DECLARE C1 CURSOR FOR SELECT ID FROM T WHERE ID < 10 ORDER BY \"COUNT\";
	EXEC SQL OPEN C1;
	EXEC SQL FETCH C1 INTO :v;
	if (bad()) return 3;
	EXEC SQL CLOSE C1;
	printf(\"%ld\\n\", v);"
echo "-- a quoted keyword column in INSERT and UPDATE column lists"
case_ "insert-quoted-columns" 3 "14" "	EXEC SQL INSERT INTO T (ID, \"COUNT\", \"SELECT\") VALUES (40, 0, 14);
	if (bad()) return 4;
	EXEC SQL SELECT \"SELECT\" INTO :v FROM T WHERE ID = 40;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "update-quoted-column-SELECT" 3 "99" "	EXEC SQL UPDATE T SET \"SELECT\" = 99 WHERE ID = 40;
	if (bad()) return 4;
	EXEC SQL SELECT \"SELECT\" INTO :v FROM T WHERE ID = 40;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
echo "-- a string literal that is punctuation"
case_ "insert-literal-paren" 3 "(" "	EXEC SQL INSERT INTO W (ID, S) VALUES (30, '(');
	if (bad()) return 4;
$(readback 30)"
case_ "insert-literal-minus" 3 "-" "	EXEC SQL INSERT INTO W (ID, S) VALUES (31, '-');
	if (bad()) return 4;
$(readback 31)"
echo "-- no -sql_dialect switch: gpre takes dialect 3 from the database, as in the report"
case_ "db-cstring-DATABASE" db "DATABASE" "	s = \"DATABASE\";
	printf(\"%s\\n\", s);" "\"DATABASE\""
case_ "db-quoted-column-COUNT" db "11" "	EXEC SQL SELECT \"COUNT\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
echo "-- dialect 2, which looks quoted words up as dialect 3 does"
case_ "d2-string-literal-COUNT" 2 "2" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'COUNT';
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "d2-cstring-READY" 2 "READY" "	s = \"READY\";
	printf(\"%s\\n\", s);" "\"READY\""

echo; echo "== Must not change =="
echo "-- dialect 3 cases that already work"
case_ "quoted-column-DATE" 3 "12" "	EXEC SQL SELECT \"DATE\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "quoted-column-ORDER" 3 "13" "	EXEC SQL SELECT \"ORDER\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "string-literal-NULL" 3 "2" "$(lookup NULL)"
case_ "string-literal-DATABASE" 3 "3" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'DATABASE';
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
case_ "quoted-table-ORDER" 3 "7" "	EXEC SQL SELECT ID INTO :v FROM \"ORDER\" WHERE ID = 7;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "gdml-quoted-table-ORDER" 3 "7" "	START_TRANSACTION;
	FOR X IN \"ORDER\" WITH X.ID = 7
		printf(\"%ld\\n\", (long) X.ID);
	END_FOR;
	COMMIT;"
case_ "gdml-quoted-context" 3 "1" "	START_TRANSACTION;
	FOR \"x\" IN T WITH \"x\".ID = 1
		printf(\"%ld\\n\", (long) \"x\".ID);
	END_FOR;
	COMMIT;"
# A column and a table that share a quoted keyword name: once the column has been read,
# "ORDER".ID must still find the table.
case_ "quoted-column-then-table-ORDER" 3 "13 7" "	long t = -1;
	EXEC SQL SELECT \"ORDER\" INTO :v FROM T WHERE ID = 1;
	if (bad()) return 3;
	EXEC SQL SELECT ID INTO :t FROM \"ORDER\" WHERE \"ORDER\".ID = 7;
	if (bad()) return 4;
	printf(\"%ld %ld\\n\", v, t);"
# A single-quoted database handle: dialect 3 reads 'DB' as the handle DB, dialect 1 as a file name.
case_ "connect-quoted-handle" 3 "1" "	EXEC SQL DISCONNECT ALL;
	EXEC SQL CONNECT 'DB';
	if (bad()) return 3;
	EXEC SQL SELECT ID INTO :v FROM T WHERE S = 'x';
	if (bad()) return 4;
	printf(\"%ld\\n\", v);"
case_ "quoted-procedure-SUM" 3 "42" "	EXEC SQL SELECT R INTO :v FROM \"SUM\";
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "quoted-generator-COUNT" 3 "0" "	EXEC SQL SELECT GEN_ID(\"COUNT\", 0) INTO :v FROM RDB\$DATABASE;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "cchar-comma-in-for" 3 ",1" "	START_TRANSACTION;
	FOR X IN T WITH X.ID = 1
		printf(\"%c%ld\\n\", ',', (long) X.ID);
	END_FOR;
	COMMIT;"
case_ "gdml-context-field" 3 "1" "	START_TRANSACTION;
	FOR X IN T WITH X.ID = 1
		printf(\"%ld\\n\", (long) X.ID);
	END_FOR;
	COMMIT;"
case_ "d3-lowercase-cstring" 3 "database" "	s = \"database\";
	printf(\"%s\\n\", s);" "\"database\""
case_ "d3-unquoted-count-star" 3 "3" "	EXEC SQL SELECT COUNT(*) INTO :v FROM T WHERE ID < 10;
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
echo "-- dialect 1, where gpre never looks quoted words up"
case_ "d1-cstring-DATABASE" 1 "DATABASE" "	s = \"DATABASE\";
	printf(\"%s\\n\", s);" "\"DATABASE\""
case_ "d1-cstring-context-X" 1 "X" "	START_TRANSACTION;
	FOR X IN T WITH X.ID = 1
		printf(\"%s\\n\", \"X\");
	END_FOR;
	COMMIT;" "\"X\""
case_ "d1-dblquote-string" 1 "2" "	EXEC SQL SELECT ID INTO :v FROM T WHERE S = \"COUNT\";
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "d1-string-literal-DATE" 1 "3" "$(lookup DATE)"
case_ "d1-insert-literal-NULL" 1 "NULL" "	EXEC SQL INSERT INTO W (ID, S) VALUES (12, 'NULL');
	if (bad()) return 4;
$(readback 12)"

echo; echo "== Not fixed here: quoted names gpre already knows, and an older HAVING bug (dialect 3) =="
# In dialect 3 gpre looks every quoted word up, and one that names the open context X is read
# as X, so it wants X.<field>. That's a name, not a keyword, so a different question:
# - "X" can be a quoted context ("gdml-quoted-context" above); telling it from a C string
#   needs a look past the token.
# - 'X' is always a string, but skipping the lookup for single quotes also changes what
#   CONNECT 'DB' means ("connect-quoted-handle" above).
# Reported, not counted in the exit code.
KNOWN=1
echo "-- a quoted keyword used as a new name where gpre checks the name isn't taken: an UPDATE or"
echo "   DELETE alias, a PREPARE statement name, a GDML context. Fails the same on master and the fix."
echo "-- a GROUP BY column that shares its name with a table, then HAVING: gpre ends the statement"
echo "   early and the rest lands in the C (also unquoted, and in dialect 1). Master stops at"
echo "   \"ORDER\" with an error; the fix gets past it to the older problem, so gpre only warns"
echo "   and the C doesn't compile."
case_ "update-alias-ORDER" 3 "1" "	EXEC SQL UPDATE T \"ORDER\" SET S = 'x' WHERE \"ORDER\".ID = 1;
	if (bad()) return 3;
	printf(\"1\\n\");"
case_ "delete-alias-ORDER" 3 "1" "	EXEC SQL DELETE FROM W \"ORDER\" WHERE \"ORDER\".ID = 99;
	if (bad()) return 3;
	printf(\"1\\n\");"
case_ "prepare-quoted-COUNT" 3 "1" "	char stmt[] = \"SELECT ID FROM T\";
	EXEC SQL PREPARE \"COUNT\" FROM :stmt;
	if (bad()) return 3;
	printf(\"1\\n\");"
case_ "gdml-quoted-context-ORDER" 3 "1" "	START_TRANSACTION;
	FOR \"ORDER\" IN T WITH \"ORDER\".ID = 1
		printf(\"%ld\\n\", (long) \"ORDER\".ID);
	END_FOR;
	COMMIT;"
case_ "group-by-having-ORDER" 3 "1" "	EXEC SQL SELECT COUNT(*) INTO :v FROM T WHERE ID = 1 GROUP BY \"ORDER\" HAVING \"ORDER\" = 13;
	if (bad()) return 3;
	printf(\"%ld\\n\", v);"
case_ "gdml-literal-context-X" 3 "6" "$(gdml_lookup X)"
case_ "cchar-context-X" 3 "X" "	START_TRANSACTION;
	FOR X IN T WITH X.ID = 1
		printf(\"%c\\n\", 'X');
	END_FOR;
	COMMIT;"
case_ "cstring-context-X" 3 "X" "	START_TRANSACTION;
	FOR X IN T WITH X.ID = 1
		printf(\"%s\\n\", \"X\");
	END_FOR;
	COMMIT;" "\"X\""
KNOWN=""

printf '\n%d passed, %d failed, %d known\n' "$pass" "$fail" "$known"
[[ $fail -eq 0 ]] || printf 'failed: %s\n' "${failed[*]}"
if [[ -n "${KEEP:-}" ]]; then
  mkdir -p "$KEEP"
  for f in "$W"/*.epp "$W"/*.c; do [[ -f "$f" ]] && sed "s|$W|@W@|g" "$f" > "$KEEP/$(basename "$f")"; done
fi
printf "drop database;\n" | "$ISQL" -q "$DBSPEC" >/dev/null 2>&1 || true
rm -rf "$W"
exit "$fail"
