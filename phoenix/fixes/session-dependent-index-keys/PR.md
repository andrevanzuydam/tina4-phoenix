# Pull request draft - not posted

**Title:** Fix #9420 - Refuse index expressions and conditions that depend on the session
**From:** `andrevanzuydam/tina4-phoenix:fix/session-dependent-index-keys` **into** `FirebirdSQL/firebird:master`

---

Fixes #9420, fixes #9355, fixes #9356. Related to #9280.

An index key is computed in the session that stores the row and looked up in the session that reads it. When the expression or the partial condition depends on the session - its time zone, its DECFLOAT rounding, the current date, the user - two sessions store different keys for the same value, and a query through the index misses rows a natural scan returns (4.0.7, 5.0.4 and master: index 1 row, natural 2). With this change `CREATE INDEX` refuses such a definition: "Expression or condition of index @1 depends on the session (@2)", where @2 names the setting or keyword (`SET TIME ZONE`, `SET DECFLOAT ROUND`, `CURRENT_DATE`, `AT LOCAL`, `RDB$GET_CONTEXT` ...).

**Why refuse rather than fix the keys:** computing keys in fixed settings (UTC, default rounding) would only move the mismatch to the read side - the query still evaluates `cast(ts as timestamp) = X` in its own session, so a session at +02:00 would look up a key nobody stored. Refusing the definition is the only way that never returns wrong rows, and it also covers `CURRENT_DATE` / `CURRENT_TIMESTAMP` in partial indexes (#9355, #9356), which go stale with time even in one session.

## Fix

- New `ExprNode::sessionDependency(tdbb, csb)`, next to `deterministic()`. The default walks the children and catches the implicit conversions the engine makes in the session's settings: a type with a time zone meeting a date/time type without one (or text, where they're compared or the result has a zone), and DECFLOAT meeting a type it rounds from or into. Overrides: the `CURRENT_*` and `LOCALTIME*` nodes, `CURRENT_USER/ROLE/SCHEMA`, `CURRENT_CONNECTION` and the other internal values, sequences, `AT LOCAL` and `AT TIME ZONE` on a value without a zone, `CAST` between those types, DECFLOAT arithmetic, `DECODE` / simple `CASE` comparisons, and system functions that aren't both deterministic and constant by their own flags (`RDB$GET_CONTEXT`, `RAND`, `GEN_UUID` ...), plus `ROUND`, `QUANTIZE`, `MAXVALUE`/`MINVALUE` comparisons and the DECFLOAT math functions. Pattern matches and concatenation keep the zone in the text, so they don't count. The compiled `RseNode`, aggregate and union nodes walk their parts, so a subquery is checked inside rather than refused.
- `StoreIndexNode` runs it on the compiled expression and condition, so a `COMPUTED BY` column is seen through. Only `CREATE INDEX` asks for it: gbak restore, `ALTER INDEX ... ACTIVE` and existing databases are unchanged. The error is raised after the compiler scratch is deleted and the compiled statements are released.
- New message `isc_dyn_index_session_dependent` (DYN 337). `doc/sql.extensions/README.expression_indices` and `README.partial_indices` say what's refused and what to use instead (`EXTRACT`, `DATEDIFF`, `TRUNC`).

## Testing

- [`cases.sql`](cases.sql), 66 definitions: with the fix 43 are refused and 23 created; master creates all 66. Queries through the kept indexes return the same rows as a natural scan.
- Debug build (`--enable-developer`, Linux) at this tip: the same 43 / 23, no assertion.
- Full firebird-qa run, master 844f240552 against the fix, same machine: master 86 failed, 2965 passed, 181 skipped; the fix 86 failed + 3 errors, 2962 passed, 181 skipped. The fix fails exactly the eight tests below (with their current upstream files) and nothing else; five tests that failed on master passed on the fix.
- Fork CI: <queued for 47a65e7a55 - fill in>

firebird-qa:
- New `gh_9420_test.py` ([fix/session-index-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/session-index-test)): fails on master, passes with the fix.
- Eight existing tests create an index this now refuses; they're changed on [fix/session-index-test-updates](https://github.com/andrevanzuydam/firebird-qa/tree/fix/session-index-test-updates), one commit each, and all eight pass on the fix: `core_4937`, `core_5606`, `gh_7257`, `gh_8793`, `test_79b12a6f` and `test_all_cases_basic` use a session-independent expression instead (they test something else), while `core_2833` (#3219, the `CURRENT_DATE` index itself) and `test_decfloat_ddl_indices` expect the refusal on 6.0.

## Compatibility

- DDL scripts from 3.0-5.0 that create such indexes fail on 6.0; restoring a backup that holds one still works, and so does `ALTER INDEX ... ACTIVE` on it.
- DDL replicated from an older primary to a 6.0 replica fails the same way.

## Not covered

- Indexes already in a database keep their mixed keys until the user drops or rewrites them.
- #9280: a parallel `ALTER INDEX ... ACTIVE` of such an existing index in a session with non-default settings still mixes the owner's and the workers' settings; #9413 fixes that part.
- Stored functions and UDRs aren't checked, even when not `DETERMINISTIC`; nor text holding `'NOW'` or `'TODAY'` cast to a date/time type, nor `MAKE_DBKEY` with a name resolved through the search path. A subquery whose key depends on other rows is allowed, as before - it doesn't depend on the session, but it isn't safe either.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
