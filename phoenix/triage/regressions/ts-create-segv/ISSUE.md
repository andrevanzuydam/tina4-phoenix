# Issue draft - NOT posted (waits for Andre)

**Title:** CREATE TABLE in a tablespace created by an earlier attachment crashes in PAG_allocate_pages()

---

On master, a table can't be created in a tablespace once the database has been closed and opened again since the tablespace was made: the engine crashes in `PAG_allocate_pages()`. Reading any existing table of that tablespace first avoids it.

```sql
-- attachment 1
create tablespace ts file '/tmp/ts.dat';
commit;
-- attachment 2, after the database was closed (embedded: a new isql)
create table t (id int) tablespace ts;
-- isql exits with SIGSEGV; through a server, the server dies
```

- Embedded: isql exit 139, `EXC_BAD_ACCESS` at address 0x8 in `PAG_allocate_pages()`.
- SuperServer: the server process dies, stack `PAG_allocate_pages()` <- `DPM_create_relation_pages()` <- `DPM_create_relation()` <- `CreateRelationNode::execute()`.
- Measured on master `ab8ca77377` and `370a178c83`, macOS arm64.
- `select count(*) from keep` (a table in `ts`) before the CREATE makes it work, so it looks like the tablespace's page space isn't opened before the first page is allocated in it.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
