#!/usr/bin/env bash
# Issue 791 gate: full firebird-qa suite on master (g791-m, 3791) and the fix (g791-fix, 3792),
# same qa checkout (gh-791 worktree: upstream firebird-qa master + gh_791_test.py). Run through full-lock.sh.
R=/Users/mac/projects/phoenix-qa-runs
Q=/Users/mac/projects/tina4-phoenix/phoenix/qa/qa.sh
export QA_SRC=/Users/mac/projects/firebird-qa-wt/gh-791
cd $QA_SRC
echo "--- $(date '+%T') pair: qa $(git log --oneline -1 | cut -c1-60)"
for e in g791-m g791-fix; do
  E=/Users/mac/projects/phoenix-engines/$e
  $Q start $E
  $Q run $E $e-full > $R/$e-full.log 2>&1
  echo "== $(date '+%T') $e-full: $(grep -aE '[0-9]+ (passed|failed).* in [0-9]' $R/$e-full.log | tail -1)"
  grep -aE '^(FAILED|ERROR) tests/' $R/$e-full.log | awk '{print $2}' | sed 's/ -.*//' | sort -u > $R/$e-full-fail.txt
  $Q stop $E
done
echo "failing on the fix, not on master:"; comm -13 $R/g791-m-full-fail.txt $R/g791-fix-full-fail.txt
echo "failing on master, not on the fix:"; comm -23 $R/g791-m-full-fail.txt $R/g791-fix-full-fail.txt
echo "== $(date '+%T') full done"
