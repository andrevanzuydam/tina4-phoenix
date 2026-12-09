# Review r1 - ci-ai-expansion-compare (#4388 / CORE-4060)

Branch `origin/fix/ci-ai-expansion-compare` (52a09dfb51), net diff against `upstream/master`: one hunk in `src/intl/lc_narrow.cpp` `LC_NARROW_compare`, which gates the expansion tie-breaker ("quandary") on `!(impl->texttype_flags & TEXTTYPE_secondary_insensitive)`.

## What I checked

- **Root cause confirmed.** For a family3 collation with ACCENT INSENSITIVE, `LC_NARROW_family3` (lc_narrow.cpp:932) sets `TEXTTYPE_secondary_insensitive`. With the default MULTI-LEVEL=0 it also sets `TEXTTYPE_non_multi_level`, so `LC_NARROW_string_to_key` (lc_narrow.cpp:302-345) emits the primary weights only, for every key type, and the key of Ü is the key of UE. `LC_NARROW_compare` skips secondary (and tertiary under CI) but still sets `save_quandary` when one side is on the first half of an expansion (`LC_HAVE_WAITING`). So compare says Ü != UE while the UNIQUE/SORT keys say they're equal. That's the reported split: DISTINCT and unique keys use `INTL_KEY_UNIQUE` (SortedStream.cpp:277, AggNodes.cpp:443, btr.h:464), while GROUP BY boundaries, `=` and the unique duplicate check on insert use compare.
- **Is the gate complete for the shipped tables?** I scanned every `src/intl/collations/*.h` for expansion entries (`IsExpand=1`) whose primary equals that of the first expanded letter (script in the scratchpad, not committed). None of them shares the secondary weight with that letter. In every accent sensitive collation, then, the secondary level already separates an expansion from its letters in both the key and the compare, so the quandary can only decide equality when the secondary level is off. Gating on `TEXTTYPE_secondary_insensitive` covers every case where key and compare can disagree. Tertiary-insensitive-only (CI) collations aren't affected, as the secondary weights still differ.
- **Multi-level (`'MULTI-LEVEL=1'`).** Here SORT keys keep the secondary level, so Ü and UE get different sort keys but compare equal. That's the documented `TEXTTYPE_SEPARATE_UNIQUE` contract (lc_narrow.cpp:916, "order more precise than equivalence"), and Retrieval.cpp:1019 already switches non-unique index lookups to a partial key for it. Consistent.
- **Specials.** Family3 with CI/AI sets `TEXTTYPE_ignore_specials`, so the `special_scan` tail isn't reached. Nothing changes there.
- **Threads, lifetimes.** It's a pure function over immutable tables. No attachments, contexts or open/close pairs are involved, and nothing here would trip an fb_assert.
- **Keys/ODS.** `string_to_key` is unchanged, so existing indexes stay valid and no ODS or index rebuild is needed. This is the only direction that's safe for existing data. Making the key distinguish Ü from UE instead would invalidate every CI_AI index on narrow collations.
- **Upstream.** `git diff origin/fix/ci-ai-expansion-compare upstream/master -- src/intl/lc_narrow.cpp` is exactly this hunk. The last upstream change to the file is "INTL cleanup" (648c4add51), unrelated. No PRs turn up for `4388`, `CORE-4060`, `LC_NARROW_compare`, `lc_narrow` or "accent insensitive expansion". The issue has a single user comment and nothing from a developer.
- **firebird-qa.** No `core_4060`/`gh_4388` test exists. Tests that combine narrow collations with ACCENT INSENSITIVE: `bugs/core_1366_test.py` (FR_FR CI_AI, no expansion characters, unaffected), `bugs/core_1384_test.py` (ES_ES_CI_AI / FR_FR with LIKE, which goes through canonical, unaffected), `bugs/core_3056_test.py` (pxw_cyrl DDL only). None of them pins Ü/Ä/Ö/ß/Æ/Þ equality under an AI collation.

## Findings

### should-fix 1 - PR draft still has placeholders
`phoenix/fixes/ci-ai-expansion-compare/PR.md`, Testing section: "Full suite: QA_RESULT. The fork's CI: CI_RESULT." Fill both in or drop the sentence before posting.

### should-fix 2 - PR text doesn't name the built-in collation whose answers change
`ES_ES_CI_AI` (ld.cpp:375 → `ISO88591_56_init`, lc_iso8859_1.cpp:240) is built in, goes through `LC_NARROW_family3` with CI|AI, and its table `bl88591es0.h` has expansions for Æ/æ → AE, ß → ss and Þ/þ → TH. After the change, `'ß' = 'ss'` and `'Æ' = 'AE'` become TRUE under `ES_ES_CI_AI`, the same as for any user `... FROM <narrow> ACCENT INSENSITIVE` collation (PXW_INTL, DE_DE, FR_FR, etc.: ß/SS, Þ/TH, Ä/AE, Ö/OE, Ü/UE). It's correct, since the keys already said so, but a reviewer will want it stated. Add one sentence: "Under any accent insensitive narrow collation, including the built-in ES_ES_CI_AI, a character with an expansion (Ä, Ö, Ü, ß, Æ, Þ...) now compares equal to the letters it expands to, as its index key already did. Data that slipped into a unique index as 'different' (the reporter's case) can't be rebuilt, before or after; after the change an UPDATE that rewrites such a key is refused as a duplicate."

### should-fix 3 - firebird-qa test needed upstream; local test misses ß and the built-in collation
`test.py` covers Ü/Ä/Ö against UE/AE/OE, GROUP BY, DISTINCT, PK and the indexed lookup, and it goes red→green (9 fail → 19/19). Add:
- `ß` vs `ss` (and `SS`) under `pxw_intl ... accent insensitive`. It's the classic expansion, and its secondary is the only thing that separates it from `s` in PXW_INTL (`pw1252intl.h` entry 223: `FIRST_SECONDARY + 2` vs `s` `+0`).
- one check under the built-in `ES_ES_CI_AI` (ISO8859_1), e.g. `'Æ' = 'AE'` → eq.
- a `'MULTI-LEVEL=1'` variant of the GROUP BY / `=` check, which exercises the SEPARATE_UNIQUE path.
- `where-uses-index` should assert the plan (`set plan on`, expect `INDEX (ORT_I)`), or it doesn't show that the index path was taken.

For upstream, write it as `tests/bugs/gh_4388_test.py` (WIN1252 script, isql `charset='win1252'`, as core_1366 does with iso8859_1), using the reporter's ORT/PK script: three inserts → the third is refused; DISTINCT and GROUP BY both give 2.

### nit 1 - comment placement and reference
lc_narrow.cpp:604-607. A comment in the middle of an `else if` condition isn't the file's habit, and upstream now cites GitHub numbers. Also, the cheap flag test can go first so it short-circuits before the XOR:

```cpp
		// An accent insensitive key has no level to tell an expansion (U-umlaut)
		// from the letters it expands to (UE), so the comparison mustn't either (#4388).
		else if (!(impl->texttype_flags & TEXTTYPE_secondary_insensitive) &&
				 ((stat1.stat_flags & LC_HAVE_WAITING) XOR (stat2.stat_flags & LC_HAVE_WAITING)) &&
				 !save_quandary)
```

### nit 2 - red evidence isn't plain master
`red-2026-12-06.md` ran on "upstream 36fcb9c344 + #4067 fix", while PR.md says "On master 9 fail". Rerun the red on a clean upstream build, or say which base was used.

### nit 3 (sibling, out of scope) - LIKE/STARTING/CONTAINING still ignore expansions
`LC_NARROW_canonical` (lc_narrow.cpp:663) maps each byte to one primary weight with no expansion, so under CI_AI `'Ü' LIKE 'U'` is TRUE and `'Ü' LIKE 'UE'` is FALSE, while `=` now says Ü = UE and Ü <> U. This predates the change (pattern matching already disagreed with the key) and doesn't block it. Worth a line in the PR ("pattern matching via canonical forms isn't touched") so nobody reads the fix as covering LIKE, and maybe a separate issue.

## Verdict

The code change is minimal and correct. It brings compare in line with the key, and the collation tables show that the secondary-insensitive gate is complete. What's left is the PR text (placeholders, the stated behaviour change) and test coverage (ß, ES_ES_CI_AI, multi-level, a firebird-qa test).

VERDICT: merge after fixes
