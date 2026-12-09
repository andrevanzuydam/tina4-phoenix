# Review r9 - fafeca95ab (issue 5748)

Fresh reviewer, same inputs plus the PR text after r8, and the Linux debug build to check claims against. Shortened; scripts in [r9-sweep/](r9-sweep/).

**VERDICT: merge after fixes** - all in the PR text; nothing wrong in the code. In positional mode an unknown source means untyped parameters, which master rejects in `GEN_port`, and nothing else can type them later because every path goes through the CAST; the only shared `dsql_par` case, named parameters, is gated. Measured: 0 statements that prepare or run on master changed.

## Findings

- **should-fix (PR text):** `trim(?)` doesn't fail in its own pass - `TrimNode::make` and `ConcatenateNode::make` build a VARYING from an unknown argument, so the CAST sees a typed source and skips it; the statement fails later in GEN. `v = trim(?)` and `v = ? || ?` work on master behind a comparison; `cast(trim(?) as varchar(10))` and `cast(? || ? as varchar(10))` fail on both. Say why, add `? || ?`.
- **should-fix (PR text):** a single parameter under a type-transparent function is typed too: `cast(upper(?) as varchar(10))` fails on master, VARYING(10) on the fix. State the full reach.
- **nit:** EXECUTE PROCEDURE and CALL aren't in any sweep, and `compare.py` can't see them; both newly work (`execute procedure q(cast(iif(1=1, ?, ?) as integer))` master "Data type unknown", fix LONG, LONG).
- **nit:** placement in `dsqlPass` vs `setParameterType` - taste; `format.isEmpty()` vs `genBlr`'s `format.hasData()`.
- **nit:** one clause on why the NOT NULL domain comes back nullable (the `hasOldDesc` merge with an unknown type).

## Checked true

Reporter's statement, IIF, simple CASE, `upper(iif(...))` matching master's comparison, `substring(iif(...))` still failing, FORMAT, the two NULL-branch spellings, named parameters, charsets (WIN1252 target on UTF8 connection, `varchar(10000)`), values through EXECUTE STATEMENT (CHAR padding, BOOLEAN, time zones, INT128 max, DECFLOAT(34), rounding, BLOB, truncation errors). Debug build: no new assert; the one abort, `stack.hasData()` in `Optimizer.h` 473, fires on `exists (select 1 from rdb$database where 1 = t.id)` with no CAST or parameter. firebird-qa test maps 1:1.

## Sweep

132 prepared statements and 12 value runs, CAST over IIF/CASE/DECODE in every clause and statement type including LATERAL, procedures, EXECUTE PROCEDURE, CALL and a PSQL function; four charset configurations in dialect 3 and in dialect 1. 21 prepare on master in dialect 3 (10 in dialect 1); none changed.
