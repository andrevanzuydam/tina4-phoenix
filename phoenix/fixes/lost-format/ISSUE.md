# Issue draft - NOT posted (waits for Andre)

**Title:** ALTER COLUMN TYPE commits without a new record format when a later DDL on the table fails (regression in 6.0)

---

With AUTODDL OFF, if a DDL statement on a table fails after an ALTER COLUMN TYPE of that table in the same transaction, the COMMIT keeps the new column type in RDB$FIELDS but makes no new record format. The table then refuses values that fit the new type. Rows stored in that transaction after the failure carry a format that never reaches RDB$FORMATS, so other attachments can't read the table ("Format 3 missing for relation"). 5.0 and older fail the COMMIT and roll the transaction back instead.

```sql
set autoddl off;
create table t (id int, s varchar(10));
commit;
insert into t values (1, 'a');
insert into t values (2, 'a');
commit;
alter table t alter s type varchar(20);
create unique index t_s on t (s);   -- fails: duplicate values
commit;                             -- succeeds
-- new attachment:
select rdb$format from rdb$relations where rdb$relation_name = 'T';   -- 1
insert into t values (3, '123456789012345');
-- string right truncation, expected length 10, actual 15
```

With rows stored after the failure:

```sql
alter table t alter s type varchar(20);
alter table t add c int, add constraint ck check (c > 0), add constraint uq unique (s);   -- fails
insert into t (id, s) values (3, '123456789012345');                                     -- works
commit;
-- new attachment:
select * from t;
-- Format 3 missing for relation "PUBLIC"."T"   (and the attachment then hangs)
```

| | RDB$FORMAT | RDB$FIELDS length | 15-character insert |
|---|---|---|---|
| master `1e3faa8d16` | 1 | 80 (varchar(20), UTF8) | refused |
| `5a65d481da` (first parent of the metacache merge) | 1, the COMMIT fails | 40 | refused, consistent |
| 5.0.4, 4.0.7, 3.0.14 | 1, the COMMIT fails | 40 | refused, consistent |

**Cause.** In 6.0 the new format is made when a statement first loads the table's new version (CacheFlag::DB_VERSION, `RelationNode::makeVersion`), and the flag is cleared right there (CacheVector.h, `ListEntry::scan`). If that statement is a DDL that then fails, its savepoint undoes the RDB$FORMATS row and RDB$FORMAT, and nothing makes them again. A plain SELECT on the table between the two statements loads it outside a savepoint, and the format survives - measured. A failed CREATE INDEX on an unknown column, or a CREATE VIEW or CREATE PROCEDURE naming an unknown column of the table, does the same. It came with the metacache merge `cbc687dbe7`: its first parent fails the COMMIT as 5.0 does.

A fix is in #PRNUMBER, with a firebird-qa test (FirebirdSQL/firebird-qa#QAPR).

Prepared with help from Claude (AI); I reviewed it.
