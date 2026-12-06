# Issue draft - not posted

**Title:** Dropping a column erases every CHECK constraint of its table

Dropping a column that one CHECK constraint uses also removes all the other CHECK constraints of the table, silently. Seen on master (6.0); the code is in `afterDeleteRelationField`, reimplemented in C++ in 9926ab88b4.

```sql
create table t (abc int not null, foo int,
    constraint c_foo check (foo > 0),
    constraint c_abc check (abc > 0));
commit;
alter table t drop foo;
commit;
insert into t (abc) values (-1);   -- accepted: C_ABC is gone too
select rdb$constraint_name from rdb$relation_constraints
 where rdb$relation_name = 'T' and rdb$constraint_type = 'CHECK';   -- no rows
```

The query looking for the CHECK constraints that depend on the dropped field joins RDB$RELATION_CONSTRAINTS, RDB$CHECK_CONSTRAINTS and RDB$DEPENDENCIES, but doesn't tie RDB$CHECK_CONSTRAINTS to the constraint it erases, so every CHECK of the table matches.

Found with help from Claude (AI); I reviewed it and ran the script.
