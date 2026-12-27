#!/usr/bin/env bash
# git bisect run step for issue 9484 in slot s1: exit 0 = still broken (old), 1 = fixed (new), 125 = can't build.
S=/Users/mac/projects/phoenix-slots/s1; P=/Users/mac/projects/tina4-phoenix
h=$(git -C $S rev-parse --short=10 HEAD); echo "--- step $h $(date +%T) $(git -C $S log -1 --format=%s | cut -c1-70)"
$P/phoenix/build/macos.sh $S > $S/../s1-bisect-step.log 2>&1; rc=$?
git -C $S diff --name-only --ignore-submodules=all | (cd $S && xargs git checkout -q --); rm -f $S/builds/make.new/config/install-sh~  # the build rewrites install-sh and Firebird.pas
[ $rc -ne 0 ] && { echo "    build failed: skip"; exit 125; }
r=$(MASTER=$S/gen/Release/firebird $P/phoenix/qa/old-red.sh $P/phoenix/triage/issues/9484/repro.sql master 2>&1 | grep INDEX_ROWS | awk '{print $2}')
echo "    INDEX_ROWS=$r"
case "$r" in 0) exit 0;; 1) exit 1;; *) exit 125;; esac
