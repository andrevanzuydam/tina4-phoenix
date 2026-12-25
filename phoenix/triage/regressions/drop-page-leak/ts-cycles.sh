#!/bin/bash
# #9496 in a tablespace: three batches of 10 create/fill/drop cycles of a table in tablespace TS,
# each in a new attachment, two read-only attachments and a sweep between. Size of the tablespace file. Embedded.
#   ts-cycles.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/tscyc-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb; TS=$S/ts.dat
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
echo "create database '$DB'; commit;" | $R/bin/isql -q
# keep: read first in every attachment - on today's master CREATE TABLE in a tablespace made by an
# earlier attachment crashes in PAG_allocate_pages() until something opens the tablespace (separate bug)
echo "create tablespace ts file '$TS'; commit; create table keep (id int) tablespace ts; commit; insert into keep values (1); commit;" | $R/bin/isql -q $DB
cycle=$(cat <<'SQL'
create table t (id int, pad varchar(200)) tablespace ts;
commit;
set term ^;
execute block as declare i int = 0; begin
  while (i < 20000) do begin insert into t values (:i, lpad('', 200, 'x')); i = i + 1; end
end^
set term ;^
commit;
drop table t;
commit;
SQL
)
for b in 1 2 3; do
  { echo "select count(*) from keep;"; for c in $(seq 1 10); do printf "%s\n" "$cycle"; done; } | $R/bin/isql -q $DB > /dev/null 2>&1 || echo " batch $b: isql exit $?"
  for n in 1 2; do echo "select 1 from rdb\$database;" | $R/bin/isql -q $DB > /dev/null 2>&1; done
  $R/bin/gfix -sweep $DB 2>&1 | grep -iE "rror" | head -2        # tablespace pages are released by a sweep
  echo " batch $b: tablespace file $(( $(stat -f %z $TS) / 8192 )) pages, main file $(echo "set list on; select mon\$pages p from mon\$database;" | $R/bin/isql -q $DB | grep -oE '[0-9]+') pages, RDB\$PAGES rows of dropped tables $(echo "set list on; select count(*) c from rdb\$pages where rdb\$relation_id >= 128;" | $R/bin/isql -q $DB | grep -oE '[0-9]+')"
done
echo " gfix: $(timeout 300 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
