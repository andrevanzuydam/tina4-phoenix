# Issue draft - NOT posted (waits for Andre)

**Title:** After DROP PACKAGE BODY the dropped functions and procedures still run (regression in 6.0)

---

After `DROP PACKAGE BODY` and `COMMIT`, the package's functions and procedures keep running their dropped bodies. That happens in the attachment that dropped the body, and in every other attachment of a SuperServer, until the database is closed. 5.0 raises "Cannot execute ... of the unimplemented package".

```sql
set term ^;
create package pk_d as begin
  function f_n returns integer;
  procedure p_n returns (r integer);
end^
create package body pk_d as begin
  function f_n returns integer as begin return 18; end
  procedure p_n returns (r integer) as begin r = 18; end
end^
commit^
select pk_d.f_n() from rdb$database^   -- 18
drop package body pk_d^
commit^
select pk_d.f_n() from rdb$database^   -- 18 (expected: unimplemented package)
execute procedure pk_d.p_n^            -- 18 (expected: unimplemented package)
```

| | same attachment | another attachment (SuperServer) | after a new attachment, database closed in between |
|---|---|---|---|
| master `1e3faa8d16` | 18, 18 | 18, 18 | unimplemented package |
| `5a65d481da` (first parent of the metacache merge) | unimplemented package | - | unimplemented package |
| 5.0.4 | unimplemented package | - | unimplemented package |

**Cause.** `DropPackageBodyNode::execute` (PackageNodes.epp) sets RDB$FUNCTION_BLR and RDB$PROCEDURE_BLR to NULL for each public routine, but it doesn't ask the metadata cache for new versions of them, as CREATE/ALTER FUNCTION and the field changes in met.epp do. The commit has nothing new to publish, so the cached routines keep their old bodies. It came with the metacache merge `cbc687dbe7`; its first parent gives the error.

A fix is in #PRNUMBER, with a firebird-qa test (FirebirdSQL/firebird-qa#QAPR).

Prepared with help from Claude (AI); I reviewed it.
