# Review r1 - fk-null-parent-key (#5248)

Branch `origin/fix/fk-null-parent-key` (f2cfb92b93), net diff against merge-base 36fcb9c344: one hunk, `src/jrd/idx.cpp` +7 in `check_partner_index` (branch lines 2314-2319). Upstream `src/jrd/idx.cpp` has not moved since the merge-base. No upstream PR for #5248 / CORE-4957 / `check_partner_index`.

## What the change does

When a parent row's PK/UK key changes or the row is deleted, `IDX_modify_check_constraints` / `IDX_check_access`-erase path call `check_foreign_key` -> `check_partner_index` for every referencing FK. The old key is looked up in the child's FK index and `check_duplicates` -> `cmpRecordKeys` confirms the match. `cmpRecordKeys` (idx.cpp:1941) counts NULL == NULL as equal for a segment and only refuses an all-NULL match, so a parent (1, NULL) "matches" child (1, NULL) and the change is refused - while `insert_key` (idx.cpp:2452) never checks a child FK with any NULL against the parent. The patch returns `idx_e_ok` early when the composed parent key has `key_nulls != 0`. That is SQL MATCH SIMPLE on both sides and matches what PostgreSQL does, which the reporter quotes. The direction is right.

## Findings

### 1. blocker - firebird-qa pins the current behaviour; two tests go red

- `/Users/mac/projects/firebird-qa/tests/functional/fkey/cascade/test_master_uk_update_if_no_cascade.py` case 2: 8 parent rows over all NULL/1000 combinations of (id1, id2, id3), each with an identical child row, no CASCADE. It updates every non-all-NULL parent to all NULLs and expects `FK_VIOLATION_335544466 = 7` - i.e. the 6 partial-NULL parents must be refused. With this patch only (1000, 1000, 1000) is refused: 1, not 7.
- `/Users/mac/projects/firebird-qa/tests/functional/fkey/cascade/test_master_uk_delete_if_no_cascade.py` case 2: same data, deletes, expects 7. Patch gives 1.
- Both DESCRIPTIONs state the rule outright: the UK row may be changed "only if there is no appropriate record in detail ... or all key fields are NULL", and both say "Discussed with Vlad, letters 16.06.2025" (written as RI coverage for #8598). So the current partial-NULL behaviour is documented in QA as intended, with hvlad in the loop.

The PR draft still carries `firebird-qa: SUBSET_RESULT` / `QA_RESULT` placeholders, so the fkey suite was not run. Change: run `functional/fkey` before anything else; the upstream PR must be framed as a deliberate behaviour change (MATCH SIMPLE, consistent with the child-side rule in `insert_key`), say up front that these two QA tests change from 7 to 1, and come with a companion firebird-qa PR (or an ask to pzotov). Given the "Discussed with Vlad" note, ask on the issue / firebird-devel which of the reporter's options A/B the team wants before opening the engine PR - this is the design question the reporter himself raised in his second comment.

### 2. should-fix - the NULL test uses a partial key, so a case-insensitive collation leaves the bug in place

`idx.cpp:2282-2300, 2313-2319`. When the partner (FK) index is non-unique and a segment's text type has `TEXTTYPE_SEPARATE_UNIQUE` (every ICU `UNICODE_CI` / `UNICODE_CI_AI` collation, unicode_util.cpp:1544-1553, and some narrow CI collations, lc_narrow.cpp:913), `segment` stops right after that segment and `IndexKey key(..., segment)` composes only the first `segment` fields (`m_segments`, btr.cpp:830). `key_nulls` only covers those. A NULL in a later segment is not seen, the early return doesn't fire, the partial lookup finds the child, and `cmpRecordKeys` (all segments, NULL == NULL) reports references present.

Traced from source, not run: `create table x (a varchar(10) character set utf8 collate unicode_ci, b int, unique (a, b)); create table y (a varchar(10) character set utf8 collate unicode_ci, b int, foreign key (a, b) references x (a, b)); insert into x values ('k', null); insert into y values ('k', null); update x set b = 1;` - still fails with the patch.

Change: test the full key, not the lookup key. Smallest complete form, in `check_foreign_key`'s PK/UK branch before the dependency loop (once per call instead of once per referencing FK, and before the root page fetch):

```cpp
else if (idx->idx_flags & (idx_primary | idx_unique))
{
	// A key with a NULL in it can't be referenced: a foreign key with a NULL
	// is never checked against its parent (see insert_key).
	IndexKey key(tdbb, relation, idx);
	if (key.compose(record) == idx_e_ok && key->key_nulls != 0)
		return result;
	...
```

(PK keys can't hold NULLs, so this is effectively the UK case; keeping `idx_primary` in the mask is harmless.) Add the `UNICODE_CI` case above to test.py.

### 3. nit - placement and form of the current hunk

`idx.cpp:2318`: the line is ~100 columns (guide prefers < 80), and it repeats the `result == idx_e_ok` test of the block right after it. If the check stays in `check_partner_index`, fold it into that block (`if (result == idx_e_ok && !(PK/UK && key_nulls))`) rather than a second guard. Moving it to `check_foreign_key` (finding 2) settles both.

### 4. nit - comment

"one without can't be equal to it" is accurate but terse; say "a foreign key without NULLs can't equal a key that has one". Mention MATCH SIMPLE so the next reader knows it is the standard's rule, not a shortcut.

## The check list

1. Paths: NO ACTION update/delete, CASCADE update/delete, SET NULL/SET DEFAULT all go through `IDX_modify_check_constraints` / the erase check -> `check_foreign_key`; the system RI triggers match with `=`, so they leave partial-NULL children alone and the check now agrees. GTT (`REL_temp_conn` -> `REL_temp_tran`) loop goes through the same function: covered. Single-segment keys: before, the all-NULL rule in `cmpRecordKeys` already let them through; now they skip the index scan - same result. Gap: finding 2.
2. Threads: read-only key composition on the caller's record; no shared state, no lock or page lifetime change (the return is after `CCH_RELEASE`). A debug build has nothing to object to.
3. Siblings: FK index creation (idx.cpp:934) and `insert_key` (2452) already skip keys with NULLs - the patch makes the parent side match them. `cmpRecordKeys`' NULL == NULL is the underlying asymmetry; changing it there would also touch unique-duplicate checks, so the narrower fix is right.
4. Behaviour change: yes - finding 1. Other fkey QA tests (`test_master_uk_on_update_cascade`, `test_restrictions_for_*_fk_fields`, `*_pk_*`) only change full keys or PKs and should stay green; not run.
5. Style: finding 3/4.
6. Test: test.py (isql, embedded, fresh DB per case) is red 11/16 before, green 16/16 after, and includes full-key controls - good. Missing: the CI-collation case (finding 2). Upstream needs the firebird-qa change from finding 1 rather than a new test; a new `bugs/gh_5248_test.py` with the issue's script is still worth proposing.
7. Upstream: not fixed on master, no PR found; issue open since 2015, no core-dev comment.

VERDICT: rework
