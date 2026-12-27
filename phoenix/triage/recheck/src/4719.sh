#!/usr/bin/env bash
# 4719: the misspellings from the issue's patch, searched in the whole source tree at a commit,
# then the spellings the patch used, to show where the text lives now.
# usage: 4719.sh <firebird checkout> <commit>
cd "$1" || exit 1
for w in supress priviledge; do
  echo "$w: $(git grep -i -c "$w" "$2" -- src | wc -l | tr -d ' ') files"
done
git grep -n -i "suppress" "$2" -- src/gpre/gpre.cpp | head -3
git grep -n -i "no permission for\|privilege" "$2" -- src/include/firebird/impl/msg/jrd.h | head -3
