# Review r1 - blob-compare-priority (fix/blob-compare-priority, #3646)

Diff reviewed: `git diff $(git merge-base origin/fix/blob-compare-priority upstream/master) origin/fix/blob-compare-priority` - one file, `src/jrd/cvt2.cpp`, +22. Merges cleanly onto current upstream/master (the only newer upstream change to cvt2.cpp, 5a3023e640 `CVT2_same_strings`, is unrelated).

Upstream: issue #3646 (CORE-3278, Dmitry Yemanov) still open, no comments. No PR found for `3646`, `CORE-3278`, `CVT2_blob_compare`; `CVT2_compare` only hits #9108 (merged, prepare-time literal conversion, unrelated). Not fixed upstream.

## Findings

### 1. blocker - the blob is converted to the other value's exact type and scale, so it rounds and overflows where a VARCHAR does not
`src/jrd/cvt2.cpp:114-127` (`compareBlobAsValue`)

The fix copies the other operand's descriptor (`dsc desc = *value`) and `MOV_move`s the blob into it. For exact numerics that means the blob's text is coerced into the other side's dtype *and scale*: `blb::move` -> `move_to_string` -> `CVT_get_long/int64/...` -> `adjustForScale` (src/common/cvt.cpp:1256), which rounds half-up and range-checks.

A VARCHAR does not take that path. In `CVT2_compare` every numeric case (`dtype_short`, `dtype_long`/`int64`, `quad`, `real`, `double`, `dec64`, `int128`; cvt2.cpp:592-691) checks `arg2->isText()` first and calls `cmp_numeric_string()` (cvt2.cpp:222), which parses the string to its *own* numeric type and scale with `CVT_get_numeric` and then compares exactly. So the stated goal - "a blob compares like a VARCHAR holding the same text" - does not hold:

| expression | VARCHAR (cmp_numeric_string) | BLOB with this patch |
|---|---|---|
| `'1.5' = 2` | false | **true** (1.5 rounds to 2) |
| `'1.4' = 1` | false | **true** |
| `'1.4' > 1` | true | **false** |
| `'3000000000' > 1` | true (parsed as int64) | **numeric overflow error** (moved into a LONG) |
| `'40000' = smallint_col` | compares | **overflow error** |

These are wrong results, not just different errors, so this blocks.

**Change:** don't convert the blob to the other type; materialise it as text and recurse, so the existing string-vs-X rules (including `cmp_numeric_string` and the date/time `CVT_move` cases) apply by construction:

```cpp
	case dtype_blob:
		if (arg2->dsc_dtype != dtype_blob && !arg2->isText())
		{
			// Compare the blob contents the same way as a string, using the data type
			// priority rules (see cmp_numeric_string() and the datetime cases above)
			thread_db* tdbb = JRD_get_thread_data();
			const TTypeId ttype = (arg1->dsc_sub_type == isc_blob_text) ?
				arg1->getTextType() : TTypeId(ttype_binary);

			MoveBuffer buffer;
			UCHAR* address = nullptr;
			const ULONG length = MOV_make_string2(tdbb, arg1, ttype, &address, buffer);	// limit = true

			dsc text;
			text.makeText((USHORT) length, ttype, address);
			return CVT2_compare(&text, arg2, decSt);
		}

		return CVT2_blob_compare(arg1, arg2, decSt);
```

`MOV_make_string2` (src/jrd/mov.cpp) already reads a blob into a `MoveBuffer`, closes it (`BLB_get_data(..., true)`), and raises `blob_truncation` over `MAX_COLUMN_SIZE` - the same limit `move_to_string` enforces today. This also removes the fixed 32-byte buffer and the `fb_assert` on its size, and needs no new static helper. (`CVT2_compare(text, number)` swaps to `-CVT2_compare(number, text)` via the priority table, so there is no recursion back into the blob case.)

### 2. should-fix - the test doesn't cover rounding or range, so it is green on a wrong fix
`phoenix/fixes/blob-compare-priority/test.py`, `CASES`

`scaled` (`'1.50' = 1.5`) passes with either approach because the literal already has scale -1. Add the cases from finding 1, each checked VARCHAR == BLOB: `'1.5' = 2` (0), `'1.4' = 1` (0), `'1.4' > 1` (1), `'3000000000' > 1` (1), and a SMALLINT/NUMERIC(4,2) column case. They are red on the current branch and should go green with the change above. Also worth one non-ASCII case with a UTF8 text blob (`cast('٣' ...)` style digits are not numeric, but a UTF8 blob holding `'12'` exercises the charset path of `MOV_make_string2`), and a sub_type 0 (binary) blob against a number.

### 3. should-fix - upstream will want a firebird-qa test
There is no firebird-qa test for CORE-3278 / GH-3646 (`grep -rln "3278\|3646" tests` finds nothing). Upstream review will expect `tests/bugs/gh_3646_test.py` with the issue's two queries plus the rounding cases above, VARCHAR and BLOB side by side. `core_5167` (`cast('true' as blob) > false` must error) is the only existing pin in this area and stays untouched (boolean has higher priority than blob, so it is handled by the `dtype_boolean` case, not this one).

### 4. nit - dead conditions in the new `dtype_blob` branch
`src/jrd/cvt2.cpp:694-695`

`arg2` can never be `dtype_array`, `dtype_dbkey` or `dtype_boolean` here: their priorities (24, 25, 26) are higher than blob's (23), so `CVT2_compare` has already swapped them into `arg1` at line 500. Keep the condition to what can happen - `arg2->dsc_dtype != dtype_blob && !arg2->isText()` - and if the boolean rationale matters, say it in a comment ("boolean vs blob is handled by the dtype_boolean case"). As written it suggests the boolean exclusion is what keeps core_5167 green, which it isn't.

### 5. nit - style
- `const_cast<dsc*>(blob)` to feed `MOV_move` disappears with finding 1's change (`MOV_make_string2` takes `const dsc*`).
- Comment wording: "the blob is converted to the other type the way a string would be" is exactly what isn't true today (finding 1); with the rework the comment should point at the priority rules / `cmp_numeric_string()`, not describe a conversion.
- The surrounding code obtains `tdbb` with `SET_TDBB(tdbb)` in this file (`CVT2_compare`, `CVT2_blob_compare`); `JRD_get_thread_data()` is also used in cvt2.cpp (`CVT2_same_strings`), so either is acceptable.

## Other checks
- **Paths:** NULLs never reach `CVT2_compare` (`MOV_compare` asserts non-null). Empty blob vs number: `''` -> conversion error, same as VARCHAR. Blob vs date/time/timestamp(_tz): the current patch and the suggested rework agree (both go through `CVT_move` from text). Blob vs blob and blob vs string: unchanged (`CVT2_blob_compare`).
- **Behaviour change:** `cast('abc' as blob sub_type text) = 1` goes from FALSE to "conversion error from string" - consistent with VARCHAR and stated in PR.md; it belongs in the release notes. Callers affected are every `MOV_compare` user (BoolNodes comparison/BETWEEN/IN, DECODE/CASE in ExprNodes.cpp:5100, MIN/MAX/GREATEST/LEAST), all of which now follow the same rules - intended.
- **Lifetimes:** the blob opened inside `MOV_move` (and `MOV_make_string2` in the rework) is closed by `BLB_get_data(..., true)` on the normal path; on an exception it is left to transaction cleanup, same as the existing `move_to_string`/`CVT2_blob_compare`. No fb_assert concern beyond the buffer-size assert that the rework removes.
- **Threads:** no shared state touched.
- **Siblings:** `CVT2_blob_compare`'s "string" branch (cvt2.cpp:911-954) still stringifies a non-string `arg2` (`CVT2_make_string2`), but after this change it is only reached for text, so it is not a live sibling. No other comparison path special-cases blobs against numbers.

VERDICT: merge after fixes
