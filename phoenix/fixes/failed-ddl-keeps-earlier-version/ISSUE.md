# Issue - posted 2026-12-30 as [#9546](https://github.com/FirebirdSQL/firebird/issues/9546)

**Title:** A failed ALTER FUNCTION or ALTER PROCEDURE undoes the earlier ALTER of it in the same transaction, and the cache keeps the old routine after COMMIT

---

When a routine is altered twice in one transaction and the second ALTER fails, the COMMIT stores the first ALTER in RDB$FUNCTIONS or RDB$PROCEDURES, but the metadata cache keeps the old routine. In SuperServer every attachment then runs the old body until the database is closed. It came with the metadata cache merge `cbc687dbe7`; its first parent `5a65d481da` and 5.0.4 run the new body after the COMMIT.

```sql
set autoddl off;
set term ^;
create function f returns integer as begin return 18; end^
commit^
alter function f returns integer as begin return 20; end^
-- fails: unknown column
alter function f returns integer as begin return (select no_such_column from rdb$database); end^
commit^
select f() from rdb$database^   -- 18 on master, 20 expected
select rdb$function_source from rdb$functions where rdb$function_name = 'F'^   -- "begin return 20; end"
```

Measured on master `1e3faa8d16` (6.0.0.2626), macOS arm64:

| | 5.0.4 | master |
|---|---|---|
| same attachment, inside the transaction | 18 (5.0's cache isn't transactional) | 18 |
| same attachment, after COMMIT | 20 | **18** |
| SuperServer, a second attachment connected throughout, after A's COMMIT | 20 | **18** |
| new attachment after the database was closed | 20 | 20 |

The same happens for ALTER PROCEDURE and for a packaged function through RECREATE PACKAGE BODY. A failed ALTER of a different routine, and a failed ALTER followed by a good one, behave.

**Cause (read in source).** `CreateAlterFunctionNode::execute` and `CreateAlterProcedureNode::execute` catch a failure after asking for a new cache version and call `CacheElement::rollback()`. That removes every uncommitted cache version of the routine made by the transaction, the first ALTER's included. At COMMIT the first ALTER's deferred work then commits the newest version left, the old committed one, so nothing new is published.

A table altered and then hit by a failing ALTER TABLE loses its new format the same way; that one is #9517.

Prepared with help from Claude (AI); I reviewed it.
