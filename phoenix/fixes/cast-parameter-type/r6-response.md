# Answer to review r6 - in `fafeca95ab`, the firebird-qa test and PR.md

| Finding | What was done |
|---|---|
| should-fix: FORMAT comment | "where the source's type isn't the target's" (`fafeca95ab`, no change in behaviour). The direct-parameter FORMAT description is named in the PR as a sibling this change leaves alone. |
| should-fix: nested NULL branch, type through string functions | Both measured again and named in the PR: the nested NULL branch now gets the CAST's type (fails on master), the swapped shape stays `NULL` on both; `cast(upper(iif(...)) as integer)` gets `INTEGER` like master's comparison. Both shapes are in r6's `s3.sql`/`s1.sql`, which `sweep-all.sh` reruns. |
| should-fix: testing row cites reviews and an unverifiable count | The row links the sweep scripts on the fork and drops "reviews". |
| nit: `source &&` | Kept: `CastNode` can be built empty and filled later, and the check costs nothing; `fromNode` on a null source would crash. |
| nit: descriptor made twice | Deliberate, as the reviewer says; no change. |
| nit: QA substitution | Anchored to `^R\s`; red/green rerun in step 3. |
