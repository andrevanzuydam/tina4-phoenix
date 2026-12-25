# Issue draft - NOT posted (waits for Andre)

**Title:** gfix -v -full frees the page inventory page of a tablespace (6.0)

---

In a database with a tablespace, `gfix -v -full` reports page 1 of the tablespace as an orphan and "fixes" it by marking it free. Page 1 is the tablespace's page inventory page. The next allocation in the tablespace takes it, and from then on the tablespace is corrupt: "page 1 is of wrong type (expected page inventory, found index root)".

**Reproduce** (master `370a178c83`, embedded, macOS arm64; script `repro.sh` next to this file):

```sql
create database 'test.fdb';
create tablespace ts file 'ts.dat';
commit;
create table t1 (id int) tablespace ts;
commit;
```

```
gfix -v -full test.fdb
    Warning: Page (2, 1) is an orphan
    Validation finished: 0 errors, 1 warnings, 1 fixed
```

Then, in a new attachment:

```sql
select count(*) from t1;
create table t2 (id int) tablespace ts;
commit;
-- Statement failed, SQLSTATE = XX001
```

`gfix -v -full -n` afterwards: 1 page error, `Page (2, 1) wrong type (expected page inventory encountered index root)`.

**Expected:** no warning, nothing fixed, and the tablespace keeps working.

**Where (read in source; the cause is a theory, not traced in a debugger):** `Validation::walk_pip()` (validation.cpp ~2501) fetches, with marking, the page inventory pages of each page space that `findPageSpace()` knows at that moment. A tablespace's page space is opened only when it's first used, which is later, during the relation walk. So its page inventory page is never marked, and the orphan pass (~1405) takes page 1 as unused. That pass skips only the header page for a tablespace (`number > HEADER_PAGE`).

Prepared with help from Claude (AI); I reviewed it.
