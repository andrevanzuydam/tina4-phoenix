# Answer to review r5 - in `099d45f1a4` and PR.md

| Finding | What was done |
|---|---|
| should-fix: "connection charsets" not backed by run.sh | The claim is backed after all - reviews r1, r2, r3 and r5 ran with real connection charsets (`-ch`), and `sweep-all.sh` reruns them all - but the PR line now names both: database default charsets NONE, UTF8, WIN1252 and connection charsets UTF8, WIN1252. |
| nit: Not covered misses shapes | Added: subquery, aggregate/window function, derived-table column, CASE whose test and results are all parameters. |
| nit: NULL-branch reasoning | The PR now gives only the reason that holds: it would change the description of a statement that prepares today. |
| nit: "nothing is cached on the source" | "on the source node itself", with the children's unknown type named. Both builds named in the Testing line; one line that this is the CAST part split out of `fix/parameter-types-in-expressions`. |
| nit: comment under ASF's note | Moved above the lambda with a blank line between (`099d45f1a4`, no change in behaviour). |
| nit: compare.py splitting | Fixed in `compare.py` and `r2-sweep/compare2.py`: one-line blocks end where they start, and `delete`, `merge`, `with` start a statement. Sweeps rerun on the new tip. |
