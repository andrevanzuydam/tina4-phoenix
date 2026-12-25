#!/bin/bash
# RDB$PAGES rows of a dropped table whose pages were already freed once, and reused since:
# made with stalemaker2-9496: frees only the data pages and keeps the pointer and root pages and the rows, as a crash half way through a release would leave it.
# Then the database is opened by <engine>: does it free them a second time?
#   stale-v1.sh <engine>
V1=~/projects/phoenix-engines/stalemaker2-9496; NEW=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/stalev2-$(basename $NEW)
rm -rf $S; mkdir -p $S; DB=$S/test.fdb; export ISC_USER=SYSDBA ISC_PASSWORD=masterkey
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3;"
check="set list on; select (select count(*) from u) u_rows, (select sum(iif(pad = lpad('', 200, 'y'), 0, 1)) from u) u_bad from rdb\$database;"
export FIREBIRD=$V1
echo "create database '$DB'; commit;" | $V1/bin/isql -q
{ fill t x; echo "drop table t; commit;"; } | $V1/bin/isql -q $DB 2>&1 | grep -i rror
echo "$peek" | $V1/bin/isql -q $DB > /dev/null 2>&1            # marker 256 -> 257
{ fill u y; echo "$peek"; } | $V1/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror' | tr -s ' ' | paste -sd';' - | sed 's/^/ stalemaker2 frees the data pages only, u reuses the pages: /'
export FIREBIRD=$NEW
for n in 1 2; do echo " $(basename $NEW) attach $n: $(echo "$peek" | timeout 60 $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
{ fill w z; echo "$check"; } | timeout 120 $NEW/bin/isql -q $DB 2>&1 | grep -E 'U_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
echo " gfix: $(timeout 120 $NEW/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
