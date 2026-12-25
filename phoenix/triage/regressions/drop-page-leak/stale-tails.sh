#!/bin/bash
# RDB$PAGES rows, data and pointer pages of a dropped table whose big-record and blob tails were
# already freed and reused (made with stalemaker3-9496, which releases only the tails, as a crash
# half way through a release could leave it). Opened by <engine>: are the tails freed again?
#   stale-tails.sh <engine>
MK=~/projects/phoenix-engines/stalemaker3-9496; NEW=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/stalet-$(basename $NEW)
rm -rf $S; mkdir -p $S; DB=$S/test.fdb; export ISC_USER=SYSDBA ISC_PASSWORD=masterkey
fill() { cat <<SQL
create table $1 (id int, big varchar(20000), b blob sub_type text);
commit;
set term ^;
execute block as
  declare i int = 0; declare j int; declare s varchar(20000); declare b blob sub_type text;
begin
  while (i < 60) do begin
    s = ''; j = 0;
    while (j < 555) do begin s = s || uuid_to_char(gen_uuid()); j = j + 1; end
    b = null; j = 0;
    while (j < 1800) do begin b = blob_append(b, uuid_to_char(gen_uuid())); j = j + 1; end
    insert into $1 values (:i, :s, :b); i = i + 1;
  end
  b = null; j = 0;
  while (j < 300000) do begin b = blob_append(b, uuid_to_char(gen_uuid())); j = j + 1; end
  insert into $1 values (-1, '', :b);
end^
set term ;^
commit;
SQL
}
peek="select 'ROWS', rdb\$relation_id, rdb\$page_type, count(*) from rdb\$pages where rdb\$relation_id >= 128 group by 2, 3;"
check="set list on; select count(*) u_rows, sum(iif(id < 0 or (char_length(b) = 64800 and char_length(big) = 19980), 0, 1)) u_bad, sum(iif(id = -1 and char_length(b) <> 10800000, 1, 0)) u_bad_big from u;"
export FIREBIRD=$MK
echo "create database '$DB'; commit;" | $MK/bin/isql -q
{ fill t; echo "drop table t; commit;"; } | $MK/bin/isql -q $DB 2>&1 | grep -i rror
echo "$peek" | $MK/bin/isql -q $DB > /dev/null 2>&1
{ fill u; echo "$peek"; echo "$check"; } | $MK/bin/isql -q $DB 2>&1 | grep -E 'ROWS|U_|rror' | tr -s ' ' | paste -sd';' - | sed 's/^/ stalemaker3 frees the tails only, u reuses them: /'
export FIREBIRD=$NEW
for n in 1 2; do echo " $(basename $NEW) attach $n: $(echo "$peek" | $NEW/bin/isql -q $DB 2>&1 | grep -E 'ROWS|rror|onsist' | tr -s ' ' | paste -sd';' -)"; done
{ fill w; echo "$check"; } | $NEW/bin/isql -q $DB 2>&1 | grep -E 'U_|rror|onsist|corrupt' | tr -s ' ' | paste -sd';' - | sed 's/^/ after a new table: /'
echo " gfix: $(timeout 300 $NEW/bin/gfix -v -full $DB 2>&1 | tr -s ' \t\n' ' ' | cut -c1-200)"
