# Pull request draft - not posted

**Title:** Fix #9420 - refuse index expressions and conditions that depend on the session
**From:** `andrevanzuydam/tina4-phoenix:fix/session-dependent-index-keys` **into** `FirebirdSQL/firebird:master`

---

Fixes #9420, fixes #9355, fixes #9280.

An index key is computed in the session that stores the row and looked up in the session that reads it. When the expression or condition depends on the session - its time zone, its DECFLOAT rounding, the current date, the user - two sessions put different keys in for the same value, and a query through the index misses rows a natural scan returns. With this change `CREATE INDEX` refuses such an expression or condition with "Expression or condition of index @1 depends on @2, which can differ between sessions".

## Fix

- `checkIndexSessionIndependent` (DdlNodes.epp) walks the expression and the condition after the DSQL pass and refuses:
  - `CURRENT_DATE`, `CURRENT_TIME`, `CURRENT_TIMESTAMP`, `LOCALTIME`, `LOCALTIMESTAMP`, `CURRENT_USER`, `CURRENT_ROLE`, `CURRENT_SCHEMA`, `CURRENT_CONNECTION` and the other internal values, and sequences;
  - a system function that isn't both deterministic and constant by its own flags (`RDB$GET_CONTEXT`, `RAND`, `GEN_UUID`, `RDB$ROLE_IN_USE` ...), and `ROUND` on a DECFLOAT;
  - a cast between a type with a time zone and a date/time type without one, or from text to a type with a time zone;
  - a cast that rounds a DECFLOAT or rounds into one;
  - a node that mixes a type with a time zone and a date/time type without one (or text, in a comparison), since the engine converts between them in the session time zone.
- It runs only from `CREATE INDEX`: `COMPUTED BY` columns, `ALTER INDEX ... ACTIVE` and gbak restore are unchanged, so existing databases keep opening and restoring.
- New message `isc_dyn_index_session_dependent` (DYN 337).

## Testing

<to fill: cases.sql red on master, green with the fix; gh_9420_test.py; full suite>

## Not covered

- Indexes already in a database keep working as before, wrong keys included; rebuilding them is the user's call.
- Stored functions and UDRs are not checked (even when not DETERMINISTIC), nor DECFLOAT arithmetic whose rounding or traps follow the session, nor casts from text holding 'NOW' or 'TODAY' to a date/time type.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
