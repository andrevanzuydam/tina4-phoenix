#!/bin/bash
# Global temporary tables are created (one per kind, and one dropped again), then the database is
# swept and opened again. Does the release scan survive their markers? Embedded.
#   gtt-sweep.sh <engine root>
# Expected: the sweep and the opens succeed, the tables work, no consistency check.
R=$1; S=/private/tmp/claude-501/s/708443145185/scratchpad/gtt-$(basename $R); rm -rf $S; mkdir -p $S; DB=$S/test.fdb
export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
: > $R/firebird.log
echo "create database '$DB'; commit;" | $R/bin/isql -q
printf "create global temporary table g1 (id int) on commit delete rows;\ncreate global temporary table g2 (id int) on commit preserve rows;\ncreate global temporary table g3 (id int);\ncommit;\ndrop table g3;\ncommit;\n" | $R/bin/isql -q $DB 2>&1 | grep -i rror
echo " markers: $(echo "select 'M', rdb\$relation_id, rdb\$page_type from rdb\$pages where rdb\$relation_id >= 128 and rdb\$page_type > 255;" | $R/bin/isql -q $DB 2>&1 | grep -E '^M|rror' | tr -s ' ' | paste -sd';' -)"
echo " sweep: $(timeout 60 $R/bin/gfix -sweep $DB 2>&1 | tr -s ' \n' ' ' | cut -c1-120) rc $?"
echo " open, use: $(printf "insert into g1 values (1);\ninsert into g2 values (2);\nselect count(*) from g2;\ncommit;\n" | timeout 60 $R/bin/isql -q $DB 2>&1 | tr -s ' \n' ' ' | cut -c1-120)"
echo " rows left: $(echo "select 'M', rdb\$relation_id, rdb\$page_type from rdb\$pages where rdb\$relation_id >= 128 and rdb\$page_type > 255;" | $R/bin/isql -q $DB 2>&1 | grep -E '^M|rror' | tr -s ' ' | paste -sd';' -)"
echo " consistency checks: $(grep -ci 'consistency check' $R/firebird.log)"
