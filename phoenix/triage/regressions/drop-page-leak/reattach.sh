#!/bin/bash
# Alex's claim on 9496: dropped tables' pages are freed on the next attach.
# Three batches of 10 cycles, each in its own attachment, two attachments that only look
# between batches, gfix only at the end (gfix -v frees orphan pages itself).
R=$1; DB=/private/tmp/claude-501/s/708443145185/scratchpad/reattach-$(basename $R).fdb
rm -f $DB; export FIREBIRD=$R ISC_USER=SYSDBA ISC_PASSWORD=masterkey
D=$(dirname "$0")
echo "create database '$DB'; commit;" | $R/bin/isql -q
for b in 1 2 3; do
  echo "batch $b: $($R/bin/isql -q $DB -i $D/cycles10.sql | grep pages | tr -s ' ')"
  $R/bin/isql -q $DB -i $D/peek.sql > /dev/null
  echo "  two attachments later: $($R/bin/isql -q $DB -i $D/peek.sql | grep -cE "rows") RDB\$PAGES rows of dropped tables, $($R/bin/isql -q $DB -i $D/peek.sql | grep pages | tr -s ' ')"
done
echo "gfix -v -full: $($R/bin/gfix -v -full $DB 2>&1 | grep warnings | tr -s ' \t' ' ')"
