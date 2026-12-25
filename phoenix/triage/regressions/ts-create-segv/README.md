# 6.0: CREATE TABLE in a tablespace made by an earlier attachment crashes (found 2026-12-25)

Found while testing the issue 9496 fix. Not reported upstream (searched "tablespace PAG_allocate_pages", "create table tablespace crash").

**Repro (measured, embedded, macOS arm64, master `ab8ca77377` and `370a178c83`):**

```sql
-- attachment 1
create tablespace ts file '/tmp/ts.dat';
commit;
-- attachment 2 (new isql)
create table t (id int) tablespace ts;
-- isql exits 139: EXC_BAD_ACCESS in PAG_allocate_pages() (address 0x8)
```

- Reading an existing table of the tablespace first in attachment 2 (`select count(*) from keep`) avoids it: the tablespace's page space is opened then.
- Theory (not traced yet): CREATE TABLE allocates the first pointer page in the tablespace's page space before anything has opened it in this database instance, so `findPageSpace()` gives null.
- Not checked yet: SuperServer after a server restart, Classic.
- Script: `../drop-page-leak/ts-cycles.sh` notes the workaround.
- Also in SuperServer (measured 2026-12-25, base `370a178c83`): after the database was closed and opened again, `create table u (...) tablespace ts` killed the server, `PAG_allocate_pages()` <- `DPM_create_relation_pages()` <- `CreateRelationNode::execute()` (crash reports firebird-2026-12-25-141148.ips on base, -141246.ips on the fix build).
