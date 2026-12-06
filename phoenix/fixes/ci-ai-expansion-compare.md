# CI_AI narrow collation: =, GROUP BY, DISTINCT and keys disagree on expansions (#4388)

**Upstream check (2026-12-06).** No upstream PR covers it; #4388 (2013) has only the reporter's follow-up. `upstream/master` is `36fcb9c344`; this branch is cut from it.

**Problem.** With `create collation ci_ai for win1252 from pxw_intl case insensitive accent insensitive` and rows MÜNCHENBUCHSEE, MUNCHENBUCHSEE, MUENCHENBUCHSEE:
- `=` finds each row equal only to itself, GROUP BY gives 3 groups, DISTINCT gives 2
- the three rows go into a primary key, but rebuilding the key fails with a duplicate (MÜ... / MUE...), so a restore fails too
- `where ort = 'MÜNCHENBUCHSEE'` through an index finds 1 row
- the same for Ä/AE, Ö/OE

**Cause (read in source).** PXW_INTL expands Ü to U + E. `LC_NARROW_string_to_key` drops the secondary and tertiary levels for an accent and case insensitive collation, so Ü and UE get the same key: unique keys, DISTINCT (sort keys) and index lookups treat them as equal. `LC_NARROW_compare` has one more tie-breaker below the tertiary level, the "quandary" (one side came from an expansion), and returns non-zero: `=`, GROUP BY and the final check after an index lookup treat them as different.

**Fix.** The comparison skips the quandary when the collation is secondary (accent) insensitive, exactly where the key has no level that tells an expansion from the letters it expands to. Case or accent sensitive collations keep it, as their keys and comparisons already agree (the secondary level differs). The key code is unchanged, so existing indexes keep their bytes.

**What it means.** Under CI_AI, Ü = UE everywhere: `=`, GROUP BY, DISTINCT, unique keys. A second row MUENCHEN after MÜNCHEN is refused on insert instead of breaking the key's rebuild later. U stays different from UE, so MUNCHEN is its own row - Ü = U and Ü = UE at once can't both hold without U = UE.

**Proof.** [test.py](ci-ai-expansion-compare/test.py), WIN1252 database and connection:
- Ü/UE, ü/ue, Ä/AE, Ö/OE equal under CI_AI; U/UE different
- DISTINCT and GROUP BY both 2; each row's count of equal rows matches its group; MIN = MAX inside each group
- unique index refuses the pair; the PK refuses the second insert; the PK rebuilds once only distinct rows are left; an indexed `=` finds both rows
- unchanged: CI and plain PXW_INTL keep Ü ≠ UE, DISTINCT 3 and a unique index; case and accent still ignored under CI_AI
- red 10/19 on upstream `36fcb9c344`, [green 19/19](ci-ai-expansion-compare/green-2026-12-06.md)
- firebird-qa: the 364 tests with collations or WIN125x fail the same 9 as master

**Not covered.** A database that already holds such pairs in a CI_AI unique key keeps them; the next rebuild refuses them as before (now `=` agrees with that). Other narrow collations with expansions follow the same rule; only PXW_INTL was measured.

**Branch.** `fix/ci-ai-expansion-compare` (`52a09dfb51`), PR text in [PR.md](ci-ai-expansion-compare/PR.md), not posted.
