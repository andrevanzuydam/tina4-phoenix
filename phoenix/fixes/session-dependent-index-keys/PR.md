# Pull request draft - not posted

**Title:** Fix #9420 - Refuse index expressions and conditions that depend on the session
**From:** `andrevanzuydam/tina4-phoenix:fix/session-dependent-index-keys` **into** `FirebirdSQL/firebird:master`

---

Fixes #9420, fixes #9355, fixes #9356. Related to #9280.

An index key is computed in the session that stores the row and looked up in the session that reads it. When the expression or the partial condition depends on the session - its time zone, its DECFLOAT rounding, the current date, the user - two sessions store different keys for the same value, and a query through the index misses rows a natural scan returns (4.0.7, 5.0.4 and master: index 1 row, natural 2). With this change `CREATE INDEX` refuses such a definition: "Expression or condition of index @1 depends on the session (@2)", where @2 names the setting or keyword (`SET TIME ZONE`, `SET DECFLOAT ROUND`, `CURRENT_DATE`, `AT LOCAL`, `RDB$GET_CONTEXT` ...).

**Why refuse rather than fix the keys:** computing keys in fixed settings (UTC, default rounding) would only move the mismatch to the read side - the query still evaluates `cast(ts as timestamp) = X` in its own session, so a session at +02:00 would look up a key nobody stored. Refusing the definition is the only way that never returns wrong rows, and it also covers `CURRENT_DATE` / `CURRENT_TIMESTAMP` in partial indexes (#9355, #9356), which go stale with time even in one session.

## Fix

- New `ExprNode::sessionDependency(tdbb, csb)`, next to `deterministic()`. The default walks the children and catches the implicit conversions the engine makes in the session's settings: a type with a time zone meeting a date/time type without one (or text, where they're compared or the result has a zone), DECFLOAT meeting a type it rounds from or into, and a DECFLOAT used by a node that doesn't return one (rounded into a whole number, a length, a position or a scale). Overrides: the `CURRENT_*` and `LOCALTIME*` nodes, `CURRENT_USER/ROLE/SCHEMA`, `CURRENT_CONNECTION` and the other internal values, sequences, `AT LOCAL` and `AT TIME ZONE` on a value without a zone, `EXTRACT(TIMEZONE_*)` of a value without a zone, DECFLOAT arithmetic, `DECODE` / simple `CASE` comparisons, aggregates computing a DECFLOAT, a DECFLOAT offset in `LAG`/`LEAD`/`NTH_VALUE` and a `LAG`/`LEAD` default moved into the value's type, and system functions that aren't both deterministic and constant by their own flags (`RDB$GET_CONTEXT`, `RAND`, `GEN_UUID` ...), plus `RSA_ENCRYPT` and `RSA_SIGN_HASH` (random padding, though flagged deterministic), `ROUND`, `QUANTIZE`, `MAXVALUE`/`MINVALUE` comparisons and the DECFLOAT math functions. Pattern matches and concatenation keep the zone in the text, so they don't count.
- One conversion rule, `ExprNode::conversionSessionDependency(from, to)`, judges `CAST` and every argument moved into a stored function's or procedure's parameter; besides the zone and DECFLOAT cases it refuses a `TIME` turned into a `TIMESTAMP`, which takes today's date; a `TIME` compared with a `TIMESTAMP`, or brought together with one into a timestamp result, is refused for the same reason (measured: it becomes today's timestamp). The compiled `RseNode`, aggregate, union and window nodes (frame bounds included, and a DECFLOAT frame offset or a `RANGE` bound on a DECFLOAT order key refused) walk their parts, so a subquery is checked inside rather than refused; a DECFLOAT `FIRST`/`SKIP` count and the type `UNLIST ... RETURNING` converts its text into are checked too.
- `StoreIndexNode` runs it on the compiled expression and condition, so a `COMPUTED BY` column is seen through. `CREATE INDEX` asks for it, and so do `ALTER COLUMN ... TYPE`, `ALTER COLUMN ... COMPUTED BY` and `ALTER DOMAIN ... TYPE`, which rebuild the dependent indexes on a new meaning. gbak restore, `ALTER INDEX ... ACTIVE`, renames and existing databases are unchanged. The check runs on the compiled tree before the statement is built; on an error the compile pool is dropped, and an already-compiled index expression is released.
- New message `isc_dyn_index_session_dependent` (DYN 337). `doc/sql.extensions/README.expression_indices` and `README.partial_indices` say what's refused and what to use instead (`EXTRACT`, `DATEDIFF`, `TRUNC`).

## Testing

- [`cases.sql`](cases.sql) ([`run-cases.sh`](run-cases.sh)), 110 definitions and four `ALTER`s: with the fix 71 are refused, 39 created, the three `ALTER`s that would give an index a session-dependent meaning are refused and the fourth goes through. Master creates all 110 and runs all four `ALTER`s. A refused `ALTER` leaves the index as it was: still active and used by the plan, inserts after it are indexed, and `gfix -v -full` finds 0 errors (measured).
- Debug build (`--enable-developer`, Linux) at ea92b1636ed: the same 71 / 39 and three refused `ALTER`s, no assertion.
- Full firebird-qa run, master 844f240552 against the fix at ea92b1636ed, same macOS arm64 machine: master 86 failed, 2965 passed, 181 skipped; the fix 86 failed + 3 errors, 2962 passed, 181 skipped. The fix fails exactly the eight tests below (with their current upstream files) and nothing else; five tests that failed on master passed on the fix.
- Fork CI at ea92b1636ed: 22 of 24 builds pass, one Windows Docker build still running <fill in>; macOS arm64 got no runner on the fork (cancelled before its first step, as on 27 of the fork's last 30 runs), and the release build above is a macOS arm64 build.

firebird-qa:
- New `gh_9420_test.py` ([fix/session-index-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/session-index-test)): five refused shapes, two allowed, and a refused `ALTER COLUMN TYPE`; fails on master, passes with the fix (measured).
- Eight existing tests create an index this now refuses; they're changed on [fix/session-index-test-updates](https://github.com/andrevanzuydam/firebird-qa/tree/fix/session-index-test-updates), one commit each, and all eight pass on the fix: `core_4937`, `core_5606`, `gh_7257`, `gh_8793`, `test_79b12a6f` and `test_all_cases_basic` use a session-independent expression instead (they test something else), while `core_2833` (#3219, the `CURRENT_DATE` index itself) and `test_decfloat_ddl_indices` expect the refusal on 6.0.

## Compatibility

- DDL scripts from 3.0-5.0 that create such indexes fail on 6.0; restoring a backup that holds one still works, and so does `ALTER INDEX ... ACTIVE` on it.
- DDL replicated from an older primary to a 6.0 replica fails the same way.

## Not covered

- Indexes already in a database keep their mixed keys until the user drops or rewrites them. Such an index stops an `ALTER COLUMN ... TYPE` of a column under it, even a widening one, until it's dropped.
- `ALTER FUNCTION` or `ALTER PROCEDURE` changing a parameter type under an index doesn't rebuild or check it.
- An index on a `COMPUTED BY` column isn't rebuilt when a column under the expression changes type (as before), so it isn't checked then either.
- #9280: a parallel `ALTER INDEX ... ACTIVE` of such an existing index in a session with non-default settings still mixes the owner's and the workers' settings; #9413 fixes that part.
- The bodies of stored functions, procedures and UDRs aren't checked, even when not `DETERMINISTIC` (their arguments are, except for legacy UDFs and custom aggregates). Nor is text in a column converted to a date/time type without a zone when the text holds a zone, a two-digit year or `'NOW'` / `'TODAY'`; a literal is converted once when the index is created, so it's fixed (measured). Nor `MAKE_DBKEY` with a name resolved through the search path. A subquery whose key depends on other rows is allowed, as before - it doesn't depend on the session, but it isn't safe either.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
