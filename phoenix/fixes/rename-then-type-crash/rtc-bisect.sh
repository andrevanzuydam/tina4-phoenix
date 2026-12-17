#!/bin/bash
# Bisect the rename-then-type crash: 5.0 branch point 4f47587a72 (expected good) .. master b84db08316 (bad).
cd ~/projects/phoenix-linux
git -C dcc-bis checkout -q --detach 4f47587a72
./rtc-step.sh; rc=$?
echo "good endpoint check: exit $rc"
[ $rc -eq 0 ] || { echo "the 5.0 branch point doesn't survive - stop"; exit 1; }
cd dcc-bis
git bisect start b84db08316 4f47587a72
git bisect run ../rtc-step.sh
git bisect log > ../rtc-bisect.log
git bisect reset -q
echo bisect done
