-- Expected: the added column C2 survives a later failed ALTER TABLE: C2 can be stored and read in the transaction, after COMMIT and in a new attachment.
set autoddl off;
create table t (id int);
commit;
alter table t add c2 int;
alter table t add c3 no_such_domain;
insert into t (id, c2) values (1, 2);
select id, c2 as in_tx from t;
commit;
insert into t (id, c2) values (2, 3);
select id, c2 as after_commit from t order by id;
commit;
connect '/tmp/red.fdb' user SYSDBA;
select id, c2 as new_attachment from t order by id;
