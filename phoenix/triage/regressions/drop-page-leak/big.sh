#!/bin/bash
# A dropped table with several pointer pages: are all its pages freed and reused?
# Two cycles of 40,000 rows of 1000 bytes that don't compress, each in its own attachment, two read-only attachments between. Embedded.
#   big.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad; DB=$S/big-$(basename $R).fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey; rm -f $DB
echo "create database '$DB'; commit;" | $R/bin/isql -q
cycle="create table t (id int, pad varchar(1000)); commit; set term ^; execute block as declare i int = 0; begin while (i < 40000) do begin insert into t values (:i, lpad('', 1000, uuid_to_char(gen_uuid()))); i = i + 1; end end^ set term ;^ commit; select 'PP', count(*) from rdb\$pages where rdb\$relation_id = (select rdb\$relation_id from rdb\$relations where rdb\$relation_name = 'T') and rdb\$page_type = 4; drop table t; commit; select 'PAGES', mon\$pages from mon\$database;"
for c in 1 2; do
  echo " cycle $c: $(echo "$cycle" | $R/bin/isql -q $DB 2>&1 | grep -E 'PP|PAGES|rror' | tr -s ' ' | paste -sd';' -)"
  for n in 1 2; do echo "select 1 from rdb\$database;" | $R/bin/isql -q $DB > /dev/null 2>&1; done
done
echo " after: $(echo "select 'PAGES', mon\$pages from mon\$database;" | $R/bin/isql -q $DB 2>&1 | grep -E 'PAGES' | tr -s ' ')"
echo " gfix: $(timeout 300 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
