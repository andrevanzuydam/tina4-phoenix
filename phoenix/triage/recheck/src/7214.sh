#!/usr/bin/env bash
# Issue 7214: fbSampleKeyHolder.conf has a comment line with its '#' missing ("by the chain of sample key holders.").
# Our log: Fixed - examples/dbcrypt/fbSampleKeyHolder.conf line 10 reads "# by the chain of sample key holders."
# Expected now: in the master source and in the built engine root (examples/dbcrypt and plugins), the line starts with '#'; no uncommented line.
R="${1:?engine root}"; SRC=/Users/mac/projects/phoenix-slots/m
echo "## 7214 source $(git -C $SRC log -1 --format=%h)"
for f in $SRC/examples/dbcrypt/fbSampleKeyHolder.conf $R/examples/dbcrypt/fbSampleKeyHolder.conf $R/plugins/fbSampleKeyHolder.conf; do
  echo "-- $f"
  grep -n "chain of sample key holders" "$f"
  echo "uncommented non-blank lines: $(grep -cvE '^[[:space:]]*(#|$)' "$f")"
done
