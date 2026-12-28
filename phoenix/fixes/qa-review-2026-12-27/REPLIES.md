# Replies to mariuz's firebird-qa reviews (2026-12-27) - posted 2026-12-28 with the branch pushes; new PR qa#80

Each reply goes up together with its branch push. Branches are committed locally, not pushed.
Split each section on its `---` line: everything after it is the text that gets posted.

## qa#76 - fix/lost-format-test, local 54f73280

---

Thanks for running it, and sorry about the hang. I found where it is: without the fix, reading the rows fails with "Format 3 missing", and after that the database shutdown at the last detach waits forever, most likely on a page lock the failed read left held. The test now checks RDB$FORMAT first and only reads the rows once the format is right. On 6.0.0.2626-1e3faa8d16 it fails in that first step and the run goes on, and it passes with the fix. It's moved to `tests/bugs/gh_9517_test.py` with `ID: issue-9517` and the `ISSUE:` line.

Prepared with help from Claude (AI); I reviewed it.

## qa#61 - fix/gh-9420-test-updates, local commit on 8 commits

---

Split as you suggested. The six session-independent rewrites are in #80, from current master, and pass on 6.0.0.2626 (6 of 6). This PR now holds only `core_2833` and `test_decfloat_ddl_indices`, which wait for FirebirdSQL/firebird#9426.

Prepared with help from Claude (AI); I reviewed it.

## New PR - fix/gh-9420-test-rewrites (six commits on upstream master 3db39d76)

**Title:** Rewrite six tests whose indexes depend on the session, ahead of FirebirdSQL/firebird#9426

---

Six tests build indexes whose expression or condition depends on the session (CURRENT_DATE, CURRENT_TIMESTAMP, RDB$GET_CONTEXT). FirebirdSQL/firebird#9426 will refuse those indexes. Each test now uses a fixed value instead, which keeps what it checks. Split from #61 at mariuz's suggestion, since none of them needs the engine change.

- One commit per test: `core_4937`, `core_5606`, `gh_7257_misc_datatypes`, `gh_8793`, `test_all_cases_basic`, `test_79b12a6f`.
- **Measured:** 6 of 6 pass on 6.0.0.2626-1e3faa8d16, through SuperServer, macOS arm64. mariuz ran them on 5.0.4, 4.0.7 and 3.0.14 in #61: they pass where their markers include them.

This PR was prepared with AI help. I reviewed all changes and ran the tests. I take responsibility for this contribution and welcome constructive critique during the review process.

🤖 Generated with [Claude Code](https://claude.com/claude-code)

## qa#64 - fix/gh-791-test, local e5b46523

---

Done: the FBTEST line is gone, and a gpre that runs past 60 seconds now shows up as "gpre exit code: none, gpre timed out after 60 s" in the diff instead of a traceback.

Prepared with help from Claude (AI); I reviewed it.

## qa#65 - fix/gh-9438-test, local fbebfb8d

---

Added to NOTES: the 31 plans are pinned on purpose, and an unrelated optimizer change that alters one means updating it here.

Prepared with help from Claude (AI); I reviewed it.

## qa#66 - fix/gh-4852-test, local 3c4708ac

---

NOTES now give the build number, 6.0.0.2575-b84db08316. I'll add the `Checked on` line on an official snapshot once FirebirdSQL/firebird#9456 is in.

Prepared with help from Claude (AI); I reviewed it.

## qa#71 - fix/prepared-ddl-reexec-test, local d43dcaf1

---

Right, there's no issue for it. The DESCRIPTION now says that ID and ISSUE name the pull request with the fix, and NOTES give the build number.

Prepared with help from Claude (AI); I reviewed it.

## qa#75 - fix/drop-table-page-leak-test, local 6b0f0cf6

---

Added to NOTES in both files: at the default 8192 page size one table of 20000 such rows takes 158 pages on 6.0.0.2626 (214 on 5.0.4), so 150 is just under one table and 50 about a third of one, with how to measure it again. Agreed on holding it until FirebirdSQL/firebird#9496 has a fix in master.

Prepared with help from Claude (AI); I reviewed it.

## qa#74 - fix/type-clause-charset-test, local b3b93987 (no reply needed; push only)

NOTES: build number, and "the >=5.0 marker holds only if PR 9480 is taken for 5.0".

## qa#73 - fix/rename-then-type-crash-test, local 0359e652 (no reply needed; push only)

NOTES: build number 6.0.0.2575-b84db08316 instead of SNAPSHOT_BUILD.
