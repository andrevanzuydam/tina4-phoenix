#!/bin/bash
# Issue 5748 gate: the aborting statements on the fix tip (10ced026ae) and on master (52d10d4ff8), one by one.
cd /Users/mac/projects/phoenix-linux/cpt-dbg
docker exec fb9280 /work/cpt-dbg-each.sh cpt-dbg 2>&1 | grep -v "^/work\|Aborted" | sed 's/^cpt-dbg/fix-dbg/' > ../cpt-dbg-each-fix.txt
git checkout -q --detach 52d10d4ff8 && docker exec fb9280 /work/cpt-dbg.sh
docker exec fb9280 /work/cpt-dbg-each.sh cpt-dbg 2>&1 | grep -v "^/work\|Aborted" | sed 's/^cpt-dbg/master-dbg/' > ../cpt-dbg-each-master.txt
git checkout -q --detach 10ced026ae && docker exec fb9280 /work/cpt-dbg.sh
echo COMPARE DONE
