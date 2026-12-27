#!/usr/bin/env bash
# Issue 6443 (CORE-6198): pread/pwrite results checked against -1U in a FB_UINT64 (never true on 64-bit IO).
# Log recorded: Fixed by ba516f68a8 (in master); unix.cpp checks a signed bytes < 0 now.
# Source check (no runtime test possible: needs a failing pread/pwrite). Engine root $1 is used only to find the tree.
# Expected: ba516f68a8 and 78510edbf2 are ancestors of master HEAD; unix.cpp declares bytes signed (SINT64/ssize_t)
# and has no "-1U" comparison.
set -u; R="${1:?engine root}"; S=$(cd "$R/../../.." && pwd)
echo "-- tree $S at $(git -C "$S" log -1 --format='%h %cd' --date=short)"
for c in ba516f68a8 78510edbf2; do git -C "$S" merge-base --is-ancestor $c HEAD && echo "$c in HEAD: yes" || echo "$c in HEAD: NO"; done
F=$S/src/jrd/os/posix/unix.cpp
echo "-1U comparisons: $(grep -c -- '-1U' $F)"
grep -nE 'bytes\s*(=|<|==)|SINT64 bytes|ssize_t bytes|FB_UINT64 bytes' $F | head -20
