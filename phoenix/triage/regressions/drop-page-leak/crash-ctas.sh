#!/bin/bash
# A failing CREATE TABLE AS SELECT ... WITH DATA crashes between erasing its RDB$PAGES page rows
# and releasing its pages (crash-9496, FB9496_CRASH set). Then <engine> opens the database:
# a leak is fine, a second release is not.   crash-ctas.sh <engine>
CR=~/projects/phoenix-engines/crash-9496; NEW=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/crash-$(basename $NEW)
rm -rf $S; mkdir -p $S; DB=$S/test.fdb; export ISC_USER=SYSDBA ISC_PASSWORD=masterkey
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3; select 'PAGES', mon\$pages from mon\$database;"
export FIREBIRD=$CR
echo "create database '$DB'; commit;" | $CR/bin/isql -q
sed -n '1,/^commit;$/!p' /dev/null
FB9496_CRASH=1 $CR/bin/isql -q $DB -i $(dirname $0)/ctas-fail.sql > $S/crash.out 2>&1; echo " crash run exit code $?"
export FIREBIRD=$NEW
for n in 1 2; do echo " $(basename $NEW) attach $n: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|PAGES|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
printf "create table u (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into u values (:i, lpad('', 200, 'y')); i = i + 1; end end^\nset term ;^\ncommit;\nset list on;\nselect count(*) u_rows, sum(iif(pad = lpad('', 200, 'y'), 0, 1)) u_bad from u;\nselect count(*) src_rows from src;\n" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'U_|SRC_|rror|onsist' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
echo " gfix: $(timeout 120 $NEW/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
