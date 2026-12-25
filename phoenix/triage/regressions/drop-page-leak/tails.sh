#!/bin/bash
# A dropped table with big records (fragments on orphan pages) and blobs of one and two levels:
# are all their pages freed and reused? Two cycles, two read-only attachments between. Embedded.
#   tails.sh <engine root>
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad; DB=$S/tails-$(basename $R).fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey; rm -f $DB
echo "create database '$DB'; commit;" | $R/bin/isql -q
cycle=$(cat <<'SQL'
create table t (id int, big varchar(20000), b blob sub_type text);
commit;
set term ^;
execute block as
  declare i int = 0; declare j int; declare s varchar(20000); declare b blob sub_type text;
begin
  while (i < 300) do begin
    s = ''; j = 0;
    while (j < 555) do begin s = s || uuid_to_char(gen_uuid()); j = j + 1; end
    b = null; j = 0;
    while (j < 1800) do begin b = blob_append(b, uuid_to_char(gen_uuid())); j = j + 1; end
    insert into t values (:i, :s, :b); i = i + 1;
  end
  b = null; j = 0;
  while (j < 600000) do begin b = blob_append(b, uuid_to_char(gen_uuid())); j = j + 1; end
  insert into t values (-1, '', :b);
end^
set term ;^
commit;
drop table t;
commit;
select 'PAGES', mon$pages from mon$database;
SQL
)
for c in 1 2; do
  echo " cycle $c: $(echo "$cycle" | $R/bin/isql -q $DB 2>&1 | grep -E 'PAGES|rror' | tr -s ' ' | paste -sd';' -)"
  for n in 1 2; do echo "select 1 from rdb\$database;" | $R/bin/isql -q $DB > /dev/null 2>&1; done
done
echo " gfix: $(timeout 300 $R/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-160)"
