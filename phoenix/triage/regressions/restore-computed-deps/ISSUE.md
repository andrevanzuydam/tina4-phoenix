# Issue - posted 2026-12-07 as [FirebirdSQL/firebird#9416](https://github.com/FirebirdSQL/firebird/issues/9416)

**Title:** Restore drops the RDB$DEPENDENCIES rows of computed fields, so the functions they use can be dropped (regression in 6.0)

---

Since cbc687dbe7, a gbak restore leaves no rows in RDB$DEPENDENCIES for table computed fields. A function, procedure, sequence, domain, table or column that a computed field uses can then be dropped on the restored database, and the table fails when it's read.

```sql
create table t_ref (id int, v int);
insert into t_ref values (1, 10);
create sequence g_seq;
set term ^;
create function f_twice(x int) returns int as begin return x * 2; end^
create procedure p_cnt returns (n int) as begin select count(*) from t_ref into n; suspend; end^
set term ;^
create table test (
    id int,
    c_fn computed by (f_twice(id)),
    c_proc computed by ((select n from p_cnt)),
    c_sub computed by ((select max(v) from t_ref)),
    c_seq computed by (gen_id(g_seq, 0))
);
insert into test (id) values (1);
commit;

-- gbak -b a.fdb a.fbk ; gbak -c a.fbk r.fdb ; then on r.fdb:
select count(*) from rdb$relation_fields rf
join rdb$dependencies d on d.rdb$dependent_name = rf.rdb$field_source and d.rdb$dependent_type = 3
where rf.rdb$relation_name = 'TEST';  -- 7 on the source, 0 after restore on master

drop function f_twice; commit;  -- refused on the source ("there are 1 dependencies"), succeeds on r.fdb
select id, c_fn from test;      -- invalid request BLR at offset 1 / -function "PUBLIC"."F_TWICE" is not defined
```

| Build | Computed-field rows, source / restored | `drop function f_twice` on the restored database |
|---|---|---|
| 3.0.14, 4.0.7, 5.0.4 | 7 / 7 | refused: there are 1 dependencies |
| 6.0 at `5a65d481da` (parent of `cbc687dbe7`) | all kept | refused |
| 6.0 at `cbc687dbe7` | all lost | succeeds, then the select fails |
| master `427c899009` (6.0.0.2550) | 7 / 0 | succeeds, then the select fails |

The two 6.0 commits ran a wider script (33 dependency rows in all: computed fields on a function, a procedure and its output, a subquery, another column, a sequence and a domain, plus triggers, procedures, a view and check constraints). `5a65d481da` keeps all 33, `cbc687dbe7` keeps 21 - the 12 it loses are exactly the computed-field rows. Triggers, procedures, views (including a view's expression column) and check constraints keep theirs. Changing a computed field with `ALTER TABLE ... ALTER ... COMPUTED BY` on master still records its dependencies, so it's only the path gbak takes.

It also hits the upgrade to 6.0: a backup made on 5.0.4 and restored on master loses the same rows, and the dropped function then breaks the table the same way.

Read in source: gbak creates each RDB$FIELDS row with RDB$COMPUTED_BLR empty and fills it in at the end with an UPDATE (`update_global_field()`, src/burp/restore.epp:12318, the MODIFY at ~12340-12363). In 5.0 that UPDATE posted `dfw_arg_force_computed` (src/jrd/vio.cpp:3566 on v5.0-release), and `modify_field` in dfw.epp (6365-6374 on v5.0-release) deleted the old rows and set `REL_get_dependencies`, so the rescan stored the new ones. On master `case rel_fields` in VIO_modify (src/jrd/vio.cpp:3639-3645) only calls `rel->removeDependsFrom(fldName)`, which pushes the name onto `rel_clear_deps` (src/jrd/Relation.cpp:406). Nothing sets `REL_get_dependencies` on the new relation version, so `RSR_computed_blr` in src/jrd/met.epp:3501-3509 takes the `PAR_blr` branch instead of `MET_get_dependencies`. The `removeDepends()` call in `commit_relation` phase 3 (src/jrd/dfw.epp:3975-3979) is commented out too, so a changed computed field wouldn't lose its old rows either. DDL is fine because `CreateRelationNode` and `AlterRelationNode` set the flag themselves (src/dsql/DdlNodes.epp:9967, 10943).

My #9415 (computed fields and the record size on restore) changes the same `get_global_field` path but not this: with it applied the computed-field rows are still lost, so the two are independent.

I haven't attempted a fix, since it sits in the new metadata cache and the right place to ask for the rescan is your call - happy to send a patch if you'd like one.

A firebird-qa test is ready on my fork - [fix/restore-computed-deps-test](https://github.com/andrevanzuydam/firebird-qa/tree/fix/restore-computed-deps-test): red on master, and the same steps through isql and gbak give its expected output on 3.0.14, 4.0.7 and 5.0.4. I'll name it after this issue.

Prepared with help from Claude (AI); I reviewed it and ran the tests.
