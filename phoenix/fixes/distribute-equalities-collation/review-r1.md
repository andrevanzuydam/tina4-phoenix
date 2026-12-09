# Review r1 - distribute-equalities-collation (fix/distribute-equalities-collation, #6343)

Reviewed: `git diff $(git merge-base origin/fix/distribute-equalities-collation upstream/master) origin/fix/distribute-equalities-collation`, one hunk in `src/jrd/optimizer/Optimizer.cpp` (`Optimizer::distributeEqualities`, +13 lines). Issue #6343 (CORE-6094), test.py, red/green runs, PR.md draft.

## What the change does

In the first pass of `distributeEqualities`, a `field1 = field2` conjunct whose two sides are both text/blob with different `getTextType()` (charset or collation) is no longer put in an equivalence class. So nothing is inferred across it: neither a field equality (A = C through A = B, B = C) nor a copied literal predicate (`X(A, lit)` -> `X(B, lit)`, the second pass). The original conjunct stays on the stack, so the join itself is unchanged.

## Correctness

- **The reported case is fixed on every path through this function.** Both call sites (`Optimizer.cpp:749` base conjuncts, `:801` after the parent conjuncts are merged) go through the same first pass, so the class can't be built from the parent stack either. Classes are only built from pairs that passed the filter, and the merge pass ("A = B, C = D, B = C") only merges classes, so a class can never contain two different text types: every pair in it was checked. The second pass only looks up classes, so `LIKE`, `=`, `>`..., `CONTAINING`, `STARTING`, `SIMILAR`, `IN (...)` are all covered at once.
- `dsc::getTextType()` (`src/common/dsc.h:279`) returns the full ttype for text (charset + collation in `dsc_sub_type`), `TTypeId(dsc_scale, dsc_flags >> 8)` for text blobs and `CS_BINARY` for other blobs, so text vs text blob of the same collation still distributes, and binary blob vs OCTETS text compares equal (`CS_BINARY` is OCTETS). A column declared without COLLATE and one with the charset's default collation spelled out get the same ttype, so they still distribute. Correct.
- `getDesc(tdbb, csb, &desc)` on `FieldNode` is what `getEquiJoinKeys` (`Optimizer.cpp:3439`) already does in the same class; no state, no allocation, no lifetime concern. Nothing here is shared between threads (optimizer-local stacks).
- NULLs / empty input: unaffected; the filter only drops inferences.
- Plan effect: joins on fields of different collations or charsets lose the copied predicate on the second stream, so that stream may now go NATURAL or via the join key instead of an index on the copied literal. That is the price of the right result, and the same-collation plan is pinned by the test (both indexes).

## Findings

### should-fix

1. **`Optimizer.cpp:2445-2456` - siblings with the same mistake are left alone (suspicion, not run).** The filter only fires when *both* sides are text with different ttypes. The same wrong inference happens whenever the two fields are equal under `=` but a predicate means something else on the other side:
   - **CHAR vs VARCHAR of the same collation.** `ch = vc` is pad-insensitive, but `LIKE` / `SIMILAR TO` / `STARTING WITH` on CHAR see the trailing blanks. `where vc like 'ab'` copied to `ch like 'ab'` is false for `ch = 'ab   '`. Same ttype, so the filter lets it through.
   - **Text vs non-text** (`int_col = varchar_col`, compared numerically): `where vc like '0%'` with `vc = '01'` copied to `int_col like '0%'` (int 1 -> `'1'`) loses the row.
   A core developer will likely ask "why only collation?". Either widen the check (e.g. distribute only when the two descs agree on dtype class and ttype - `desc1.isText() != desc2.isText()` or `desc1.dsc_dtype != desc2.dsc_dtype` for text, plus the ttype check) or say in the PR description that these exist and are left for a separate issue. Reproduce both before claiming them; they are suspicions here. Note `DSC_EQUIV` / `CVT2_get_binary_comparable_desc` are too strict (length/scale) and would kill distribution for `varchar(10) = varchar(20)`, so don't reach for them.

### nits

2. **`Optimizer.cpp:2445-2447` - comment.** Upstream cites GitHub numbers now ("(see #6343)"), not CORE-6094, and the lines run past 100 columns (guide: prefer < 80). Shorter, saying why:
   ```cpp
   		// A predicate on a text field means something else on a field of another
   		// collation or charset (LIKE under UNICODE_CI vs UNICODE), so such an
   		// equality mustn't be used to infer new conjuncts (see #6343).
   ```
3. **`Optimizer.cpp:2448` - `dsc desc1, desc2;`** fine as is; matches `getEquiJoinKeys`. Nothing to change, noted only because it was checked.
4. **PR.md** still has the `QA_RESULT` and `CI_RESULT` placeholders; fill them before posting. "8 checks", "3 fail on master" matches the red run (3 FAIL, 5 ok).
5. **firebird-qa:** no test exists for this issue (`tests/bugs/core_6343_test.py` is a different ticket, CORE-6343; there is no `core_6094`/`gh_6343`). Upstream will want one (the issue's DDL plus the four "abnormal"/"correct" queries); that's pavel-zotov's to write once the fix lands, but offering the case in the PR helps.

## Test

`test.py` is good: red before (3 fails: left-join LIKE, inner-join LIKE, left-join `=`), green after (8/8), and it guards the other direction (same collation still copies the predicate and uses both indexes; same-collation case sensitivity still 0 rows). `left-join-containing` and `other-charset` pass on master too (CONTAINING is case-insensitive anyway; the WIN1252 case doesn't change the result), so they guard no regression of this fix specifically - harmless. Nothing for CHAR/VARCHAR or text/int (see finding 1).

## Upstream

Issue #6343 is open, no developer comments. No PR mentions 6343, 6094 or `distributeEqualities` (`gh pr list --state all`). `distributeEqualities` on upstream/master is identical to the merge base around the change; not fixed upstream.

## Behaviour change

Only plans for equi-joins between fields of different collation/charset that also have a predicate on one side. The PR's QA run (965 join/collation tests, same 46 failures on master and branch) found nothing pinned; no firebird-qa test found that expects the copied predicate across collations.

VERDICT: merge after fixes
