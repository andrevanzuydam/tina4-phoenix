# Review r1 - numeric-compare-scale (`fix/numeric-compare-scale` `d0138b91cb`, #567)

Net diff: one hunk in `src/jrd/cvt2.cpp` (`CVT2_compare`, `dtype_long`/`dtype_int64` case): when the scales differ, both sides are fetched with `CVT_get_int128` at the smaller scale and compared as `Int128`; equal scales keep the 64-bit path.

## What holds

- The diagnosis is right. `CVT2_compare` rescales both sides with `CVT_get_int64` to `MIN(scale)`; `99999999999999.99` at scale -5 is past int64 and `ERR_post` raises, though a comparison has nothing to store. #567's CHECK hits exactly this.
- Which arg2 types can reach the case: the priority table (`cvt2.cpp:73-111`) puts only byte/short/long/int64 below int64 (quad is 11, int128 12, floats higher); text is diverted to `cmp_numeric_string` first. `CVT_get_int128` (`common/cvt.cpp:3315`) handles short/long/int64 with `Int128::set(v, scale)`, so every reachable arg2 is covered.
- Overflow: `Int128::setScale` checks `i128limit` on every multiply and raises `isc_numeric_out_of_range`, and `CVT_get_int128` re-raises through `err`. So a scale difference big enough to overflow 128 bits still errors cleanly - no wrap. In practice int64 scales stay within 0..-18 in dialect 3 (a product of two NUMERIC(18,18) is already INT128 scale -36, checked on the fixed engine), so the comment's "any int64 rescaled fits in 128 bits" holds for reachable descriptors.
- NULLs never reach `CVT2_compare` (callers check `req_null`/`isNull` first). No shared state, no lifetimes, nothing for fb_assert to object to.
- `dtype_short` sibling is safe: both sides are SMALLINT with scale 0..-4, so 32767 * 10^4 fits SLONG.
- Applies cleanly on current upstream/master (`git merge-tree` clean; upstream's only cvt2.cpp change since the merge base, 5a3023e640, adds `CVT2_same_strings` further down).
- No upstream PR for #567 or for `CVT2_compare` (searched "567", "CVT2_compare", the error text); the issue is still OPEN. #9108 (string literals converted at prepare time) is unrelated: these operands are numeric already.
- firebird-qa: the tests that expect "numeric value is out of range" (`bugs/core_0119_test.py`, `functional/sqlite/test_b383b90278.py`, `gh_6798`, `core_5726`, the gtcs external-file and `dsql_domain_22` tests) all overflow on a cast, division or store, not on a comparison of different scales. Nothing found pinning the old error on a comparison, which agrees with the fork's full-suite run matching master.

## Findings

### should-fix 1 - the hash-join path keeps the same 64-bit rescale; equi-joins and IN/EXISTS subqueries still fail
`src/jrd/cvt2.cpp:194-199` (`CVT2_get_binary_comparable_desc`), used by `Optimizer::getEquiJoinKeys` (`src/jrd/optimizer/Optimizer.cpp:3443`).

For a hash join the optimizer asks `CVT2_get_binary_comparable_desc` for a common type and wraps the operand in a `CastNode` to it. For int64 scale -5 vs int64 scale -2 that type is int64 scale -5, so the cast of `99999999999999.99` overflows before any comparison happens. Run on `~/projects/phoenix-engines/num-fix`, which behaves as this branch (`cast(1 as numeric(16,5)) < 99999999999999.99` returns 1 there and fails on `base-5d98ffcee2`):

```sql
create table a (n numeric(18,5));
create table b (m numeric(18,2));
insert into a values (1);
insert into b values (99999999999999.99);
insert into b values (1);

select count(*) from a join b on a.n < b.m;                          -- PLAN JOIN: 1 (fixed)
select count(*) from a where a.n in (1, 99999999999999.99);          -- 1 (fixed)
select count(*) from a join b on a.n = b.m;                          -- PLAN HASH: numeric value is out of range
select count(*) from a where a.n in (select m from b);               -- PLAN HASH: out of range
select count(*) from a where exists (select * from b where b.m = a.n); -- PLAN HASH: out of range
select count(*) from a where a.n = any (select m from b);            -- PLAN HASH: out of range
```

The PR text says "The same happens in WHERE clauses and joins between columns of different scales", which reads as if joins are fixed; the most common join shape (equality, no index) is not. Smallest change, in the same file and the same spirit:

```cpp
		if (arg1->isExact() && arg2->isExact())
		{
			result->dsc_scale = MIN(arg1->dsc_scale, arg2->dsc_scale);

			// Rescaled to the smaller scale, the other value may not fit a 64-bit key
			if (arg1->dsc_scale != arg2->dsc_scale && result->dsc_dtype != dtype_int128)
				result->makeInt128(result->dsc_scale);
		}
```

(`dsc::makeInt128(SCHAR scale, ...)`, `common/dsc.h:396`.) Either do this in the same PR, or narrow the PR text to "comparisons" and log the hash-join case as a follow-up. Add the `a.n = b.m` hash-join case to `test.py` either way: it would have caught this.

Not in scope, for the record: `select n from a union [all] select m from b` also fails, but there the derived result type NUMERIC(18,5) really cannot hold the value - a datatype-derivation question, not a comparison.

### nit 1 - the INT128 case has the same overflow
`src/jrd/cvt2.cpp` `case dtype_int128` (the block right below the dtype_dec128 case). Comparing INT128 scale -36 with a small integer overflows the same way: `select 1 from rdb$database where cast(0.5 as numeric(18,18)) * cast(0.5 as numeric(18,18)) < 200` -> "numeric value is out of range" on the fixed engine (200 at scale -36 is past 1.7e38). Not #567, and 128 bits can't be widened the same way. A core developer may ask why only int64 is handled; a general fix that also covers int128 is: if rescaling one side overflows, its magnitude exceeds anything the other side can hold, so the result is that side's sign. Worth a sentence in the PR ("int128 left alone; needs a different method") or a follow-up issue, not a change here.

### nit 2 - comment
`src/jrd/cvt2.cpp:601-605`. The comment is good on the why but long, and the issue number in code is rarer in this file than in the commit message. Something like:

```cpp
			// Rescaled to the smaller scale, the value with fewer decimals may not fit
			// in 64 bits, though a comparison can't overflow. Compare in 128 bits instead.
```

The older comment at `:593` ("Since longs may overflow when scaled, use int64 instead") now sits right above the same idea one level up; fine to leave.

## Test

`phoenix/fixes/numeric-compare-scale/test.py` (read, not run): 15 cases, red on master (11 fail) and green on the branch per `red-2026-12-05.md` / `green-2026-12-05.md`. It covers the issue's insert, both operand orders, both signs, columns, an indexed column, the equal-across-scales case, and controls that must still overflow (subtraction, storing a too-big value). Good controls. Missing: an equality join between columns of different scales without an index (hash join) - see should-fix 1 - and an IN/EXISTS subquery.

Upstream needs a firebird-qa test: none exists for #567 / CORE-236 (`grep` for `issues/567`, `CORE-236`, `core_0236` finds nothing). A `bugs/gh_0567_test.py` (or the QA team's chosen name) with the issue's domain script plus one join would do.

## Style

One hunk, tabs, `const`, uses the same `CVT_get_int128` + `Int128::compare` pattern as the `dtype_int128` case two screens down - that is how a core developer would write it. An alternative some would prefer is to keep the 64-bit path and fall back only on overflow, to avoid 128-bit work on every mixed-scale comparison, but `Int128` compare is cheap and only runs when scales differ; not worth asking for.

VERDICT: merge after fixes
