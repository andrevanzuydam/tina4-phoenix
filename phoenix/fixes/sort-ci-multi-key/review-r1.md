# Review r1 - sort-ci-multi-key (fix/sort-ci-multi-key, #6196)

Net diff: `src/jrd/recsrc/RecordSource.h` (+2), `src/jrd/recsrc/SortedStream.cpp` (+20/-2). A new `SortedStream::intlKeyType()` picks INTL_KEY_UNIQUE for an INTL sort key that has another key after it, INTL_KEY_SORT for the last key, INTL_KEY_UNIQUE for everything when FLAG_UNIQUE. Used in `init()` (building the sort record) and in the refetch key check in `mapData()`.

## What holds

- Key layout: `Optimizer::generateSort()` (Optimizer.cpp ~1900-1985) lays the key items out first, in ORDER BY order, with rising offsets (null flag, then the value), and every non-key item sits at or past `keyLength`. So "a key item at a higher `dsc_address`" does mean "a later ORDER BY key". The test in `intlKeyType()` is correct.
- Consistency: `init()` and the refetch check in `mapData()` call the same helper, so a stored key and a recomputed key match. A case-only update to a non-last key is no longer counted as "key changed" in refetch mode. That is harmless, because the row's position doesn't change.
- ICU UNIQUE keys go through the same `normalize(..., true)` + compareCollator as `Utf16Collation::compare()` (unicode_util.cpp:1798-1802 vs 1974-1975), so the order of the UNIQUE key matches MOV_compare, and the ORDER BY result now agrees with the collation's equality. The ICU key levels are ordered, so the full SORT key refines the UNIQUE key, and rows equal by the collation stay next to each other under the last key.
- Narrow collations: `lc_narrow.cpp:304-338` gives UNIQUE == SORT unless the collation is multi-level and case/accent-insensitive, so PXW_* and other collations that aren't CI don't change.
- DISTINCT / GROUP BY: `PAR_sort` sets `unique` for blr_project and blr_group_by (par.cpp:1532), so FLAG_UNIQUE still gives all-UNIQUE keys. No change.
- Side benefits not mentioned in the PR: the same sort feeds window `PARTITION BY ci_col ORDER BY x` (WindowedStream.cpp:350-377 joins the partition keys and the order keys into one SortNode) and multi-key MERGE JOIN (Optimizer.cpp:3021-3036, `MergeJoin` groups by `compareKeys` memcmp). Both used to split 'a' and 'A' at the first key, and both are now fixed for a CI key that isn't the last one.
- No upstream PR for #6196 / CORE-5940 / SortedStream / INTL_KEY_SORT. The issue is still open, and upstream hasn't touched these lines.
- The test is red before (6/10 fail, red-2026-12-06.md) and green after (10/10).

## Findings

### 1. blocker - the change ignores the design the core developer set out on the issue

SortedStream.cpp:622-640 (`intlKeyType`). On #6196, asfernandes explains that the keys are non-interleaved (`<all levels of a><all levels of b>`) and that the real fix is `<level 1 a><level 1 b>...<level n a><level n b>`. He shows WIN_PTBR (whose UNIQUE key == its compare key) with F1 correct and F2 "ordered inconsistently at the case level", and he wants *both* problems fixed together. This PR applies exactly the WIN_PTBR behaviour to the non-last ICU keys. It fixes the SQL ordering bug, but it brings in the second problem he named: rows that tie on every key now come out in an arbitrary case/accent order for each non-last CI key. Example: `order by f2 collate unicode_ci, f3` over ('a','x'), ('A','x') used to give a, A every time. Now both rows have the same sort key, so the order depends on the input or the sort run. That is SQL-legal, but it is a visible change for FIRST/SKIP/OFFSET paging, and the PR text claims "the last key keeps INTL_KEY_SORT, so single-key ORDER BY results are unchanged" without mentioning multi-key ties. The reviewer who wrote the ICU code will ask why his two-problem framing isn't answered.

Concrete change (no ODS impact, because sort keys are transient). In `Optimizer::generateSort()`, when `!sort->unique`, append one extra key segment for each non-last INTL key after the last ORDER BY key: same desc, same direction, filled with INTL_KEY_SORT. Build the in-place key of every non-last INTL key with INTL_KEY_UNIQUE. The record then sorts as `<cmp a><cmp b>...<full a>`: correct by the collation first, and deterministic at the case/accent level last. This is the reachable form of asfernandes's interleaving. A literal per-level interleave would be wrong anyway, because for UNICODE_CI the accent level of `a` must sort before `b`. Mark the extra segments so `refetchRecord`/`mapData` and `MergeJoin::compareKeys` skip them (or let `compareKeys` cover only the first `keyItems.getCount()` keys of the original count). Add a test for the tie: `order by f2 collate unicode_ci, f3` with ('a','x'), ('A','x') inserted in both orders must give a, A. If you don't rework it: the PR must at least quote and answer his comment and state the tie-order change, and expect it to go to firebird-devel.

### 2. should-fix - index navigation still gives the old order, so the result now depends on the plan

btr.cpp:2764-2766: in a non-unique compound index every segment except the last is built with INTL_KEY_SORT (a unique index uses UNIQUE). With `f2 varchar(10) character set utf8 collate unicode_ci` and `create index i on a (f2, f1)`, a `select ... order by f2, f1` that the optimizer satisfies with `PLAN (A ORDER I)` (FIRST ROWS, or `rows N`) still returns a1, a3, A2, while the sorted plan now returns a1, A2, a3. Before the change both plans were wrong the same way. Now the same query answers differently depending on the plan. Changing the index keys needs a rebuild of existing indices (an on-disk key format change), so it can't go into this PR. But the PR must say so, and the test should include a case with a declared CI column and a compound index (with `set plan on`), so the gap is recorded. The cleanest option is for the optimizer to refuse navigation through a non-unique compound index whose non-last segment is a multi-level insensitive INTL key. That is an optimizer change and could be a follow-up, but name it.

### 3. should-fix - the PR draft has placeholders and misses the declared-collation path

PR.md: "Full suite: QA_RESULT. The fork's CI: CI_RESULT." are unfilled. The test only uses an explicit `COLLATE` in ORDER BY. Add a case where the column is *declared* `collate unicode_ci` (the common real-world form, and the one that meets finding 2) and one window case (`row_number() over (partition by f2 collate unicode_ci order by f1)`), which this change also fixes. Also add a legacy multi-level insensitive narrow collation if one exists (asfernandes's WIN_PTBR is non-multi-level, so there UNIQUE == SORT already; say so). The `w` table (pxw_intl) is created in SETUP but no case uses it: either add the case or drop the table.

### 4. nit - per-row loop over every map item

SortedStream.cpp:633-637: `intlKeyType()` runs for every INTL key of every row and walks *all* `m_map->items`, non-key fields and the dbkey/trans items included. The keys come first and in order (refetch code at :528-532 relies on that with `break`), so the last key is `m_map->items[m_map->keyItems.getCount() / 2 - 1]`. Smallest form:

```cpp
USHORT SortedStream::intlKeyType(const dsc* desc) const
{
	// Keys are laid out first and in order, two sort_key_def per key (null flag, value)
	const auto& lastKey = m_map->items[m_map->keyItems.getCount() / 2 - 1];

	return ((m_map->flags & FLAG_UNIQUE) || desc->dsc_address != lastKey.desc.dsc_address) ?
		INTL_KEY_UNIQUE : INTL_KEY_SORT;
}
```

(or compute it once in the constructor). Moot if finding 1 is reworked in `generateSort()`.

### 5. nit - comment style

SortedStream.cpp:624-627: the team style cites issues as "(see #6196)", not "CORE-5940". "sorts the full way" is loose wording: say "uses the full multi-level key (INTL_KEY_SORT)" and "the collation's comparison key (INTL_KEY_UNIQUE)". The header declaration (RecordSource.h:874) is fine next to `isKey()`.

### 6. nit - firebird-qa

No firebird-qa test covers #6196 / CORE-5940 (grep of tests/ for 6196 and 5940 finds only unrelated hits; no multi-key `order by ... unicode_ci, ...` result is pinned, so nothing in the suite should flip). Upstream will want `tests/bugs/gh_6196_test.py` with the reporter's three-row case for UNICODE_CI and UNICODE_CI_AI, plus the tie case from finding 1.

VERDICT: rework
