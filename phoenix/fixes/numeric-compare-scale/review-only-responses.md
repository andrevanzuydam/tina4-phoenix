# Answers to the review rounds on the compare-only split

Branch `fix/numeric-compare-scale-only`, cut from upstream master `cfe5b4e429`. Two fresh reviewers a round, each given only the diff, the issue, the tests, the PR draft and the two engines ([review-only-prompt.md](review-only-prompt.md), the prompt rounds r2-r6 of the full branch used). Raw reports: `review-only-r1a.md` to `review-only-r3b.md`.

| Round | Tip reviewed | Verdicts | Open after the round |
|---|---|---|---|
| r1 | `f12a6c2a7e` | merge after fixes, merge after fixes | tests and PR text, nits - answered below |
| r2 | `4669693579` | merge after fixes, merge after fixes | PR text, tests, nits - answered below |
| r3 | `e9366cb595` | merge after fixes (r3a: "BLOCKER as a standalone PR"), merge after fixes | **index-key rounding - waits on Andre**, the rest answered |

Every reviewer, every round: the code is right, no answer master gives changes, no plan or described type changes. Value sweeps against Python's Decimal: r1a 51,493 pairs, r1b 38,025, r2a 32,041, r2b 59,640, r3a 20,160, r3b 108,900 - every new answer right, none of master's changed.

## r1

- **Index lookups give a wrong count where master overflowed** (r1a should-fix) - an older bug: the index search value is rounded to the column's scale. Cases added to `test.py` (INFO first, counted from r2 on), PR "Not covered", issue draft `issue-index-rounding-only.md`.
- **The answer depends on the plan** (r1a nit, r1b should-fix) - PR text says so.
- **Untested paths** (r1b should-fix): simple CASE, DECODE, NULLIF, IS [NOT] DISTINCT FROM, COMPUTED BY, UPDATE OR INSERT MATCHING, INT128 at scale -54, the PSQL WHEN handler, a SMALLINT control - added, each red on master (`int128-scale-54` first written with a product that overflows by itself; replaced with r1b's values).
- **Nits:** the comment names the parameters, says why `lowLimit > value1` is written with `>` (Int128 has no `operator <`), the INT128 call is wrapped - commit `4669693579`. `dtype_quad`: unreachable from SQL, named in the PR. Equal-scale special case kept (the old path, as before). `MAX_BY10` naming: it's a local in Int128.cpp, left.

## r2

- **Overflow becomes a silent wrong count through an index** (r2a and r2b should-fix) - disclosed up top in the index bullet, cases counted with today's counts.
- **An explicit PLAN can't avoid the hash join** (r2b should-fix) and **the plan already mattered on master** (r2a) - PR text reworded.
- **Tests:** INT128 minimum against a fraction, BIGINT against a 40-place string, MIN_SINT64 equality, INTEGER against NUMERIC(9,2)/(9,9) controls - added, red on master where the overflow was.
- **firebird-qa:** `edge_less` runs `b < n`, NOTES say "every checked statement" - `28c68222`.
- **Comments** reordered and rewrapped, the INT128 comment says why - commit `e9366cb595`.
- **PR:** "costs about what it did", a CHECK that rejected every value now accepts them.

## r3

- **Blocker (r3a) / should-fix (r3b): the index wrong count shows with ordinary values and the optimizer's own plan** - NUMERIC(18,2) rows -1e12, 0, 1e12, `v < 0.0000001`: master raises, the split gives 1 (right is 2). Measured here too. Both reviewers want the index fix first or in the same PR. That's new fix code, so it needs a brief Andre has read: [../index-key-scale-rounding.md](../index-key-scale-rounding.md). Cases added (`index-key-rounding-default-plan*`, pinned at today's counts), PR text rewritten without "within a step of the range". **Open.**
- **COALESCE and CASE don't overflow** in the "Not covered" example (r3b) - measured, dropped from the PR.
- **FOR loop now fails on the increment with a different error code** (r3b) - one sentence in the PR.
- **`dtype_long` comment:** r2a called it stale, r3a/r3b want the reason kept - upstream's comment restored, commit `ab2ed371d4`.
- **Big-endian Int128 (Abseil) not built** - the PR says the runs were little-endian. r3b's aside (Abseil `I128limit` wraps on master) is a separate, pre-existing point, read in source only.
- **three-way-plan's statement overflows** (r3a nit) - the case says it's a plan check only.
- **Three commits with the same title** (r3b) - a one-commit branch for the PR once the index decision is made.
- **An Int128-at-the-smaller-scale alternative** (r3a nit) - not taken: ttmath arithmetic on every compare, and INT128 would still need the loop.
