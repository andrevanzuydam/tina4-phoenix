# Reviews r4 to r6 - `fix/numeric-compare-scale` (issue 567)

Two fresh reviewers per round, same inputs: the issue, the net diff, `test.py`, the firebird-qa test, both engines (master `cfe5b4e429`, fix at the round's tip); from r5 on, the PR draft too.

## r4 - `518ddd30da` - merge after fixes (both)

- Should-fix, PR text: working equi-joins explain a wider hash key (BIGINT = NUMERIC(18,2) 8 to 16); name the trade-off and the alternative (overflow-tolerant key cast). INT128 hash keys still overflow; name it. Common-type derivation (IN list, COALESCE, UNION, MAXVALUE) is a separate issue. Answered in PR.md.
- Should-fix, tests: 64-bit and 128-bit edges, smallint widening in the qa test. Added (`int128-edge-*`, `merge`, `minvalue`, `all-subquery`; qa test edges and the INT128 product).
- Nits: `MAX_Int128 / 10` per comparison (now a function-local static), comment wording. Fixed in `183043255a`.

## r5 - `183043255a` - merge after fixes (both)

- Should-fix, PR text: the INT128 hash-key gap covers every INT128 common key, and the answer now depends on the plan; string hash keys (`numeric = varchar`) overflow the same way; the key widening reaches every same-width mixed-scale join. Answered in PR.md.
- Should-fix: squash the branch. Done as `fix/numeric-compare-scale-pr` (`ed7b61dd59`, one commit, same tree).
- Nits: compute `-limit` once, comment wording. Fixed in `d88e95a53c`. Tests: FOR range loop, text on the left, INTEGER = NUMERIC(9,2) key, the INT128 38-vs-38 and string hash keys as INFO.

## r6 - `ed7b61dd59` - **rework (both)**

- **Blocker:** the widened key wraps both sides in a cast, and the optimizer's equivalence classes (`sameAs()`) no longer see the shared column, so three-way equi-joins that work on master change plan: `PLAN HASH (A, B, C)` becomes `PLAN HASH (A, HASH (B, C))`, an explicit PLAN too. r6b's sweep: 88 of 330 inner three-way chains change shape, including `smallint = integer = numeric(9,2)`, which can't overflow. Test added first: `three-way-plan`, red on the fix, the plan matches on master.
- Should-fix: "one step is enough" is false for literals (INTEGER at scale -10 as a hash key still overflows); the widening reaches different widths too (BIGINT = NUMERIC(4,2)); IN lists of strings are another sibling; PR claims "plans don't change" and "nothing that works changes" are false.
- Both: the `CVT2_compare` half is correct (r6a: 81,073 PSQL comparisons against Python Decimal, 8,466 overflows became right answers, none changed or wrong). Take the hash-key widening out, or redo it as an overflow-tolerant key in HashJoin.

Raw reports: the session's scratchpad (`ncs-review/r2a` to `r6b`), not kept.
