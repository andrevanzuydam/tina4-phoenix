# Issue - posted as https://github.com/FirebirdSQL/firebird/issues/9454 (2026-12-15)

**Title:** Dropping a column erases every CHECK constraint of its table

Dropping a column that one CHECK constraint reads also removes every other CHECK constraint of the table, column-level ones included, without an error or a warning. It's a 6.0 regression: 3.0, 4.0 and 5.0 keep the other constraints.

```sql
create table t (abc int not null, foo int, bar int check (bar < 10),
    constraint c_foo check (foo > 0),
    constraint c_abc check (abc > 0));
commit;
alter table t drop foo;
commit;
select count(*) from rdb$relation_constraints
 where rdb$relation_name = 'T' and rdb$constraint_type = 'CHECK';  -- 2 expected, 0 on master
insert into t (abc) values (-1);         -- accepted on master: C_ABC is gone
insert into t (abc, bar) values (1, 20); -- accepted on master: the CHECK on BAR is gone
```

**Versions measured**
- 3.0.14, 4.0.7, 5.0.4: two CHECKs left, both inserts refused.
- master `b84db08316`: no CHECKs left, both inserts accepted.

**Cause**
- Bisected to 9926ab88b4 ("Reimplement system triggers in C++/GDML code"), both built and run on Linux. Its parent 2c48a4ed06 keeps both CHECKs and refuses both inserts. 9926ab88b4 erases the CHECK on BAR and accepts that row, and on today's master C_ABC goes as well.
- The query is in `beforeDeleteRelationField` (src/jrd/SystemTriggers.epp, the `FOR ... RCL IN RDB$RELATION_CONSTRAINTS CROSS CHK IN RDB$CHECK_CONSTRAINTS CROSS DEP IN RDB$DEPENDENCIES` loop). It finds the check triggers that read the dropped field, but nothing ties CHK to the RCL row it erases. Once one check trigger reads the field, every CHECK of the table matches and each is erased.
- 5.0's trigger 23 on RDB$RELATION_FIELDS (src/jrd/trig.h before 9926ab88b4) had that join, `CHK.RDB$CONSTRAINT_NAME = RCL.RDB$CONSTRAINT_NAME`.

**Test**
- A firebird-qa test is ready on our fork, [andrevanzuydam/firebird-qa:fix/drop-column-check-test](https://github.com/andrevanzuydam/firebird-qa/blob/fix/drop-column-check-test/tests/bugs/gh_NNNN_drop_column_check_test.py). It fails on master and passes on 6.0 with the join put back. I'll rename it to this issue's number.
- If a patch would help I'm happy to send one. Putting the join back with the schema half of the key, as the other RCL/CHK joins in the file have it, makes the test pass: [andrevanzuydam/tina4-phoenix:fix/drop-column-check-cleanup-b84](https://github.com/andrevanzuydam/tina4-phoenix/commit/fix/drop-column-check-cleanup-b84).

Found with help from Claude (AI); I reviewed it and ran the scripts.
