# Review r2 - acl-name-case (fix/acl-name-case, #8212)

Diff reviewed: `git diff $(git merge-base origin/fix/acl-name-case upstream/master) origin/fix/acl-name-case` (base `36fcb9c344`, tip `da108b535a`) - one hunk, `src/jrd/grant.epp` `check_string()`, +3/-17. Code unchanged from r1 apart from the comment.

## r1 nits

- **Comment** - resolved. grant.epp:1300 now reads "Names are compared exactly, as SCL does at access-check time (see #8212)." and the second line is gone.
- **PR.md re-grant sentence** - resolved, under "Not covered". QA line filled. `CI_RESULT` is still a placeholder (REVIEW.md says left for Andre) - see nit 1.

## Upstream #9265 (merged 2026-12-07 16:08 UTC, `a2a5bd19d0`)

- Adds `case id_package:` to `squeeze_acl` (upstream grant.epp:1199-1209), calling `check_string(a, user.schema)` and `check_string(a, user.object)`. That was r1's first suspicion; it's now fixed upstream.
- No textual overlap: #9265 touches 1196-1210, our hunk is `check_string` at 1297ff. `git merge-tree --write-tree upstream/master origin/fix/acl-name-case` -> clean (tree `20ae249eea`), against upstream/master `54936f761c`.
- No semantic collision. #9265's new case goes through the same `check_string`, so package grantees get the exact comparison too. That matches scl.epp's `walk_acl`, which compares package names with its own exact `check_string` (scl.epp:1448). Upstream grant.epp still has the `UPPER7` loop (1324), so #8212 isn't fixed there.

## Net diff - nothing new wrong

Same reasoning as r1, rechecked: `MetaName::compare(ptr, len)` is the body scl.epp uses, it trims trailing blanks from the ACL string, and a length mismatch either way is non-zero. All `squeeze_acl` callers, the new `id_package` included, want the exact match. The one call that ignores the result (`id_project`/`id_organization`, upstream 1169, the CVC comment) is pre-existing and doesn't care how the comparison is done.

Correction to r1, check 4: a case-insensitive grep does find firebird-qa tests that read `RDB$ACL`. `core_4342` and `gh_6934` check ACL content (`containing <user>`, blob id masked). Both are in the 147-file ACL list and pass on both engines (identical failing lists, `phoenix-qa-runs/acl-{m,gate}-sub-1207-fail.txt`). The `functional/basic/db/test_0x/2x/3x` hits are only metadata listings of the column. So nothing pinned changes.

## firebird-qa test (`origin/fix/gh-8212-test:tests/bugs/gh_8212_test.py`, `e09498b6`)

Judged against testing-method.md:
- **Tool and path**: isql (`isql_act`), the same as the reporter. A non-privileged user runs the procedures over a server connection, as in the issue. Right tool, no driver.
- **Reporter's question, not just the example**: P1 and "p1" must both update their own column. P1_OTHER and "p1_other" are each refused the other's column, which guards against a fix that just loosens the check. N1/N2 are read back as the owner.
- **Red/green**: FAILED on master `427c899009` and `1 passed` on the fix, same engine pair (red-/green-2026-12-07.md). For 5.0.4.1812 and 3.0.14.33856, the release evidence is the test's script run through `old-red.sh`, not the pytest file. NOTES says "Confirmed bug on", which is fair.
- **Form**: `#coding:utf-8`, ID/ISSUE/TITLE/DESCRIPTION/NOTES, `db_factory`/`user_factory`, `@pytest.mark.version('>=3.0')`. The substitutions normalise the object name in the message and drop `-Effective user is`, so one expected block covers 3.0 to 6.0. That's acceptable. pzotov often writes `expected_stdout_5x/_6x` instead, but he takes this form too.
- No preconditions to guard (no config dependency). Fixtures clean up the database and user.
- It doesn't check the reporter's `RDB$ACL` listing. That's fine: the blob text varies by version and schema, and the behaviour is what matters.

## PR.md claims against the evidence

| Claim | Evidence | OK? |
|---|---|---|
| squeeze_acl/check_string used UPPER7 while scl compares exactly | upstream grant.epp:1324 vs scl.epp:1466 | yes |
| JOE and "joe" hit the same thing, JOE loses the whole table | red-2026-12-07: `user-JOE-n1` refused at "TABLE" level (no ACL entry at all) | yes |
| QA test fails on master `427c899009`, on 5.0.4 and 3.0.14, passes with the change | red/green-2026-12-07.md, REVIEW.md | yes - the releases ran the script via old-red.sh, see nit 2 |
| test.py 6 checks: 2 fail on master, 6 pass with the change; unit tests pass | red 4/6 (P1, JOE-n1), green 6/6, "No errors detected" | yes |
| 147 ACL tests, 139 run, same 6 fail on both | logs: 155 items from 147 files, 12 deselected, 4 skipped, 6 failed + 133 passed = 139; fail lists identical | yes, wording - see nit 2 |
| CI | `CI_RESULT` placeholder | not filled - nit 1 |
| Existing DB needs a re-grant | read in source (DFW rebuild in `save_field_privileges`), not measured - REVIEW.md says so | fine as worded |
| user/role same-name merge not covered | r1 suspicion, not reproduced, PR says so | yes |

Upstream duplicates: `gh pr list --search 8212` -> none; `--search check_string` -> only #9265 (different bug, merged). Issue #8212 is open with no comments.

## Findings

- **nit** - PR.md, Testing, 3rd bullet: `CI_RESULT` is still a placeholder. Fill it from the fork's CI run on `da108b535a` (or delete the sentence) before posting. This blocks posting, not merging.
- **nit** - PR.md, Testing: two wording precisions, optional. (a) "It fails on master `427c899009`, and on 5.0.4 and 3.0.14" -> "It fails on master `427c899009`, its script fails the same way on 5.0.4 and 3.0.14". (b) "of the 147 tests with GRANT, ..., 139 run" -> "of the 147 test files with GRANT, ..., 139 tests run". Optionally add "merges clean with today's master `54936f761c` (after #9265)", since the red/green base is `427c899009`.

No blockers, no should-fix. Code and test need no change.

VERDICT: merge as is
