#!/bin/bash
# Issue 791 gate step 5, inside fb9280: run the debug-built gpre and gpre_boot over the test programs
# and every .epp file in the tree.   g791-dbg-run.sh <label>    (label: fix or master)
set -uo pipefail
R=/work/g791-dbg/gen/Debug/firebird; O=/work/g791-dbg-out/$1
rm -rf $O; mkdir -p $O
export ISC_USER=SYSDBA ISC_PASSWORD=masterkey
unset FIREBIRD_BOOT_BUILD
cp $R/firebird.log $O/firebird.log.before 2>/dev/null || : > $O/firebird.log.before
/work/g791-scripts/test.sh $R embedded > $O/test.txt 2>&1
/work/g791-scripts/epp-sweep.sh /work/g791-dbg $R /work/g791-dbg/gen $O/sweep > $O/sweep.log 2>&1
cp $R/firebird.log $O/firebird.log.after 2>/dev/null || : > $O/firebird.log.after
{
  echo "test.sh: $(grep 'passed,' $O/test.txt)"
  echo "sweep: $(tail -1 $O/sweep.log)"
  echo "gpre exits by signal (128+): $(grep -rhE '^exit (1[3-9][0-9]|2[0-9][0-9])$' $O/sweep | sort | uniq -c | tr '\n' ' ')"
  echo "assert/abort text in gpre messages and test output: $(grep -rliE --include='*.err' --include='test.txt' 'assert|abort|segmentation|core dumped|AddressSanitizer|runtime error' $O/sweep $O/test.txt | wc -l)"
  echo "firebird.log lines added: $(( $(wc -l < $O/firebird.log.after) - $(wc -l < $O/firebird.log.before) ))"
} > $O/summary.txt
cat $O/summary.txt
