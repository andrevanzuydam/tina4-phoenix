#!/bin/bash
# A table is filled and dropped; then the database is opened once, and a new table of the same
# size is filled in the attachment after that. Are the dropped table's pages freed by that one
# open? Embedded.   one-open.sh <engine root>
# Expected with the fix: after the one open no RDB$PAGES rows of the dropped table, and the new
# table doesn't grow the file.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/oneopen-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
fill() { printf "create table %s (id int, pad varchar(200));\ncommit;\nset term ^;\nexecute block as declare i int = 0; begin while (i < 20000) do begin insert into %s values (:i, lpad('', 200, '%s')); i = i + 1; end end^\nset term ;^\ncommit;\n" $1 $1 $2; }
peek="set list on; select count(*) dropped_rows from rdb\$pages where rdb\$relation_id = 128; select mon\$pages pages from mon\$database;"
echo "create database '$DB'; commit;" | $R/bin/isql -q
{ fill t x; echo "drop table t; commit;"; echo "$peek"; } | $R/bin/isql -q $DB 2>&1 | grep -E "PAGES|rror" | tr -s ' ' | sed 's/^/ after the drop: /'
echo " one open: $(echo "$peek" | $R/bin/isql -q $DB 2>&1 | grep -E 'DROPPED|PAGES|rror' | tr -s ' ' | paste -sd';' -)"
echo " a new table: $({ fill u y; echo "$peek"; } | $R/bin/isql -q $DB 2>&1 | grep -E 'PAGES|rror' | tr -s ' ' | paste -sd';' -)"
