# Answer to review r4 - in `bcfb13d81f`

| Finding | What was done | Evidence |
|---|---|---|
| S1: CASE with a NULL or missing ELSE still broken | Same finding as r2 and r3. Named in the PR under "Not covered", with the reason measured in r3's answer: the CASE has typed its parameter from the NULL before the CAST is reached, the one-line widening describes the target type but fails at run time ("expected length 1, actual 3"), and it would change the description of statements that prepare on master. Pinned unchanged in `sweep.sql` section 9. | [r3-response.md](r3-response.md), [null-branch.sql](null-branch.sql) |
| S2: "eg", say why makeDesc is ignored | "e.g."; one line under ASF's note: the target type decides, so `makeDesc` and `forceVarChar` aren't used. No change in behaviour. | sweeps rerun on the new tip |
| N1: NOT NULL domain gives Nullable through CASE | A line in the PR's "Not covered". | - |
| N2: named parameters excluded | In the PR. | - |
| N3: other untyped sources | In the PR, as their own issues. | - |
