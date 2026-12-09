# Review r1 - nan-compare (fix/nan-compare, #2591)

Net diff reviewed: `git diff $(git merge-base origin/fix/nan-compare upstream/master) origin/fix/nan-compare`
(commits 53b9dd961f "Fix #2591 - ..." and d102b72f37 "Print a floating-point NaN as NaN, not \"an\"").
Merges cleanly into current upstream/master (the only upstream change to cvt2.cpp since the base is
`CVT2_same_strings`, #9352 postfix, unrelated).

## What the change does

- `src/jrd/cvt2.cpp:114-130` adds `compareFloating<T>()`: NaN == NaN, NaN > any number, else the old `==`/`>`.
  Used in the four float/double branches of `CVT2_compare` (375, 378, 639, 649).
- `src/common/cvt.cpp:394-402` short-circuits `float_to_text()` for NaN and moves the literal "NaN".

The core of #2591 is sound: the old comparator returned -1 for every comparison touching a NaN, so it was not a
total order and MAX/MIN depended on row order. The new comparator is a total order, so the row-order dependence
is gone for every NaN bit pattern. As a side benefit, no relational operator is applied to a NaN any more, which
removes the FE_INVALID that the reporter saw as `EInvalidOp` on embedded 1.5 with unmasked FPU exceptions.
`MOV_compare` -> `CVT2_compare` is what `MaxMinAggNode`, comparisons, IN-list lookup and window frames use, so
those all follow. The function is pure; no thread or lifetime concerns.

## Findings

### should-fix 1 - the "same answer with or without an index" claim holds only for positive NaN
`src/jrd/sort.cpp:696-709` and `:900-909`, `src/jrd/btr.cpp:4514/4656/4666` and `:4780-4790`,
`src/jrd/recsrc/HashJoin.cpp:822-831`.

The commit message and PR say NaN goes "above every number, the place ORDER BY already gives it". That is
true only for a NaN with the sign bit clear:

- Sort keys (`sort.cpp:765`, SKD_double) are sign-magnitude on the raw bits: a NaN with the sign bit set
  (0xFFF8000000000000 - the x86/x87 "default NaN" that C `0.0/0.0` and Delphi's `NaN` constant produce, i.e.
  the reporter's own toolchain) sorts **below -Infinity**.
- Index keys (`btr.cpp`): `temp_is_negative = (temp.temp_double < 0)` is false for any NaN, so a negative NaN
  takes the `key_data[0] ^= 0x80` branch, which clears the sign bit and leaves 0x7FF8...: the key lands
  **among the tiny negative numbers, just below zero**.
- `compareFloating` now says it is **above +Infinity**.

So with a negative NaN stored, the three still disagree: `where d > 1` drops the row with an index (key below
key(1)) and keeps it without one; `MIN(d)` via ascending-index navigation returns NaN for rows 5, -NaN, 7 but 5
without the index; ORDER BY puts it first while MAX calls it the largest. Different-payload NaNs (both signs)
also give different sort and hash keys while `compareFloating` calls them equal, so `COUNT(DISTINCT)` (sort
dedupe on key bytes) and a hash join can count/match differently from `GROUP BY` and a nested-loop join.

Concrete change: canonicalise NaN wherever the code already canonicalises negative zero (CORE-3547) - in the
two `sort.cpp` diddle blocks and in `HashJoin::computeHash`:

```cpp
if (*(double*) p == 0)
	*(double*) p = 0;
else if (std::isnan(*(double*) p))
	*(double*) p = std::numeric_limits<double>::quiet_NaN();
```
(same for float). Those keys are not persistent, so this is safe. The `btr.cpp` index key is persistent:
changing its NaN encoding would orphan existing keys (lookups and garbage collection would compute a key that
is not in the index), which is an ODS/index-rebuild question - do not change it in this PR. Instead state it in
the PR as a known residual ("a NaN with the sign bit set still gets an index key below zero; fixing that needs
an index rebuild") so a core developer can decide, and add a sign-bit NaN case to the test so the behaviour is
pinned rather than discovered. If the reviewers prefer, that residual is a firebird-devel question.

### should-fix 2 - the text-output commit is a separate fix
`src/common/cvt.cpp:394-402` (commit d102b72f37). It is not #2591, and the team rule is that a PR carries only
the fix (rejected outright: "commits or files that aren't the fix"). It also changes visible output on every
platform, not only macOS: glibc honours the space flag for NaN and prints " nan" -> "nan" (and "-nan" with
`d < 0` false -> "nan"), MSVC prints "-nan(ind)" -> "nan(ind)"; all now become "NaN". The commit message's
"`nan` comes without [a blank]" is a macOS-libc statement - say so. Move it to its own branch/PR with its own
title (no upstream issue exists for it; search `NaN in:title` found none) and its own test cases.

Within that commit:
- nit: `(UCHAR*) "NaN"` is a C-style cast that also casts away const of a literal; team style says no C-style
  casts. A `static const UCHAR nanText[] = "NaN";` (or a local `char nanText[] = "NaN";`) passed as
  `reinterpret_cast<UCHAR*>(nanText)` avoids both.
- nit: the comment says "printed the way DECFLOAT prints it", but Infinity still prints "inf"/"-inf" while
  DECFLOAT and isql (`isql.epp` `checkSpecial`) print "Infinity"/"-Infinity". Either handle infinity the
  same way in the same commit or drop the DECFLOAT claim from the comment.

### nit 3 - keep NaN handling off the hot path
`src/jrd/cvt2.cpp:118-130`. `CVT2_compare` on doubles runs per row in sorts, joins and aggregates; two
`std::isnan` calls up front on every comparison are cheap but unnecessary. The usual shape puts the ordered
cases first and handles NaN only when the values are unordered, and avoids the nested ternary:

```cpp
template <typename T>
static inline int compareFloating(T value1, T value2)
{
	if (value1 < value2)
		return -1;

	if (value1 > value2)
		return 1;

	if (value1 == value2)
		return 0;

	// At least one is NaN: NaN equals NaN and is greater than any number,
	// so this agrees with the sort and index keys
	const bool nan1 = std::isnan(value1);
	const bool nan2 = std::isnan(value2);
	return (nan1 == nan2) ? 0 : (nan1 ? 1 : -1);
}
```
Note this version applies `<`/`>` to a NaN, which raises FE_INVALID under unmasked FP exceptions; the server
masks them via `FpeControl`, so it is fine in-engine, but if the author wants to keep the "never touch a NaN
with a relational op" property (the embedded-Delphi symptom in the issue), keep the current order and add a
one-line comment saying that is why.

### nit 4 - document the design choice against DECFLOAT
NaN = NaN true matches DECFLOAT (`functional/datatypes/test_decfloat_nan_and_infinity_comparison.py` pins
`n = n - 1` as `<true>`) and PostgreSQL; NaN > numbers matches the positive-NaN sort/index order. But a
double NaN compared with a DECFLOAT goes through `CVT2_compare`'s dtype_dec64/128 branch (priority 16/17 >
14), i.e. `decQuadCompare`, which gives NaN = <number> true or raises (open upstream #9397). The PR text
should say the double/float rule is chosen to match sort and index keys and does not touch mixed
DOUBLE/DECFLOAT comparisons, so nobody reads it as covering those.

## Siblings left alone (no change asked for in this PR)
- Index key sign test (`btr.cpp`, `temp_is_negative = (x < 0)`) - see should-fix 1.
- Mixed DOUBLE vs DECFLOAT comparisons - DECFLOAT's own NaN semantics (#9397).
- `CAST(NaN AS INTEGER/BIGINT/NUMERIC)` converts without a NaN check (undefined in C++) - separate issue.

## Behaviour change / firebird-qa
No firebird-qa test stores a binary NaN in FLOAT/DOUBLE PRECISION (grep of `tests/` for nan: only DECFLOAT
tests, core_1936/core_2505 which check that functions don't produce NaN, gh_8589 PERCENT_RANK). Nothing pinned
changes. The engine itself cannot produce a double NaN (CORE-1936/2505 made functions raise), so NaN arrives
only through parameters, external routines or old data - the population this fix serves.

## Test
`phoenix/fixes/nan-compare/test.py`: 25 cases x {double, float} x {no index, index}; red 27 failed before,
green 50/50 after (red/green files). It tests the fix well for positive NaN. Gaps:
- no NaN with the sign bit set (`struct.unpack('<d', bytes.fromhex('000000000000f8ff'))[0]`) - would expose
  should-fix 1 (`gt-one` and `min-*` with index);
- no hash join (`select count(*) from t a join t b on a.d + 0 = b.d + 0` forces a hash join) and no
  different-payload NaNs for DISTINCT vs GROUP BY;
- the text cases belong with the split-out commit.
Upstream wants an end-to-end test in firebird-qa: a `tests/bugs/gh_2591_test.py` using firebird-driver
parameters (as test.py does, since a literal can't produce a NaN) is feasible and should accompany the PR.

## Upstream state
Issue #2591 is open, reopened by asfernandes ("The report is valid ... Depending on the order, NaNs are
considered as MAX or not"). No upstream PR mentions 2591, `CVT2_compare` (only #9108, merged, literal
conversion - unrelated) or `float_to_text`. Related: #4905 (open, NaN field, no fix), #9397 (open, DECFLOAT(16)
NaN compare). Not fixed upstream.

VERDICT: merge after fixes
