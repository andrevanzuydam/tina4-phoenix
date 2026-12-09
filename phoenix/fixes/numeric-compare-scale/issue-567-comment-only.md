# Issue comment draft for #567 - not posted

The pull request for this is up: PR_LINK. It fixes the comparison the domain's CHECK runs, so the insert in the report works, and so do the same comparisons in table CHECKs, PSQL, nested loop joins and IN lists.

An equality join that the optimizer runs as a hash join still overflows, as before. That's a separate change, in ISSUE_HASH. The earlier fetch command in this thread points at an older version of the branch; the PR's branch is `fix/numeric-compare-scale-only`.

Prepared with help from Claude (AI); I reviewed it.
