# Pull request draft - not posted

**Title:** Fix #1497 - DDL accepts default '' for a date type
**From:** `andrevanzuydam/tina4-phoenix:fix/default-type-check` (`74f9a299db`) **into** `FirebirdSQL/firebird:master`

---

Fixes #1497 (and #4455, closed as its duplicate).

A constant DEFAULT is stored as written and only converted when an INSERT or a call uses it, so `create table t (d date default '')` succeeds and every insert that leaves `d` out fails with "conversion error from string". With this change the constant is converted to its column, domain or parameter type when it's defined, and the DDL fails with the same error the insert would have raised.

## Where it's checked

- **Columns** - `CREATE TABLE`, `ALTER TABLE ADD`, and `ALTER TABLE ALTER ... SET DEFAULT`, including columns based on a domain.
- **Domains** - `CREATE DOMAIN`, and `ALTER DOMAIN ... SET DEFAULT` against the type the domain has after the statement, so `alter domain d set default 99999 type int` on a `SMALLINT` domain is accepted.
- **Parameters** - procedure and function parameters, packaged ones included.

Only literals are checked, with a leading minus. Context variables such as `CURRENT_USER` or `CURRENT_DATE` aren't, since their value depends on who runs the statement and when. `'NOW'`, `'TODAY'` and the other date words still pass, and a blob takes any string, as before.

One helper, `checkDefaultValue()` in `DdlNodes.epp`, does the conversion with `MOV_move` into a scratch buffer of the target's descriptor. `RelationNode::defineDefault()` now takes the target descriptor in place of its unused `dsql_fld*` argument.

## Testing

49 statements on the embedded engine ([test script on my fork](https://github.com/andrevanzuydam/tina4-phoenix/tree/phoenix/phoenix/fixes/default-type-check)): 18 bad defaults across every place above - wrong type, out of range, too long - and 31 controls, which include the date words, `-32768` into `SMALLINT`, rounding into `NUMERIC(5,2)`, blobs, booleans, `USER`, and inserts and calls that use the accepted defaults. On master the 18 are all accepted; with the change all 49 pass.

firebird-qa, full suite on macOS arm64: QA_RESULT. Unit tests pass. The fork's CI: CI_RESULT.

This changes behaviour for a script that defines a default it never uses: it now fails. A backup restores as before, because gbak writes the stored default without going through this DDL.

Prepared with help from Claude (AI); I reviewed the change and ran the tests.

🤖 Generated with [Claude Code](https://claude.com/claude-code)
