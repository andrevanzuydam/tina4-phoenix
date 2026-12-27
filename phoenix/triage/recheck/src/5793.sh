#!/usr/bin/env bash
# Issue 5793: a client fetching a result row wider than 64 KB "becomes crazy" (3.0 server + 3.0 client, remote protocol).
# Our log: Fixed - rows of 10, 20 and 40 VARCHAR(4000) columns (up to about 160 KB) fetch intact through the server.
# This rerun is EMBEDDED only (no server allowed), so it can't cover the remote protocol the report and our log are about.
# Expected now (embedded): rows of 10, 20, 40 VARCHAR(4000) columns fetch with every value 4000 characters, no error.
R="${1:?engine root}"; export FIREBIRD="$R"; unset FIREBIRD_BOOT_BUILD
W=$(mktemp -d); DB=$W/t.fdb; I="$R/bin/isql"
echo "## 5793 on $("$I" -z -q </dev/null 2>&1 | head -1 | sed 's/ISQL Version: //') (embedded)"
printf "create database '%s' user SYSDBA page_size 8192 default character set win1251;\ncommit;\n" "$DB" | "$I" -q 2>&1
for n in 10 20 40; do
  cols=$(for i in $(seq 1 $n); do printf "c%d varchar(4000)," $i; done); cols=${cols%,}
  vals=$(for i in $(seq 1 $n); do printf "rpad('',4000,'%d')," $((i%10)); done); vals=${vals%,}
  printf "create table w%d (%s);\ncommit;\ninsert into w%d select %s from rdb\$database;\ninsert into w%d select %s from rdb\$database;\ncommit;\n" $n "$cols" $n "$vals" $n "$vals" | "$I" -q -user SYSDBA "$DB" 2>&1
  printf "set list on;\nselect * from w%d;\n" $n | "$I" -q -user SYSDBA "$DB" > $W/o$n.txt 2>&1
  echo "-- $n columns, row width $((n*4000)) chars: errors: $(grep -ciE 'error|failed|SQLSTATE' $W/o$n.txt), values: $(grep -cE '^C[0-9]+ ' $W/o$n.txt), values of 4000 chars: $(awk '/^C[0-9]+ /{ if (length($2)==4000) k++ } END{print k+0}' $W/o$n.txt) (expected $((2*n)))"
done
rm -rf "$W"
