create database '/tmp/triage-4010.fdb' user sysdba;
set list on;
-- 4010
create table table1 (id integer not null, f1 integer, f2 integer, f3 integer);
alter table table1 add constraint unq1_table1 unique (f1, f2, f3);
alter table table1 add constraint pk_table1 primary key (id);
commit;
insert into table1 values (1, 1, 2, null);
insert into table1 values (2, 1, 2, null);
commit;
select count(*) rows_indexed from table1 t where f1 = 1 and f2 = 2 and f3 is null plan (t index (unq1_table1));
select count(*) rows_natural from table1 t where f1 = 1 and f2 = 2 and f3 is null plan (t natural);
alter table table1 drop constraint unq1_table1;
alter table table1 add constraint unq1_table1 unique (f1, f2, f3);
commit;
select count(*) rows_after_rebuild from table1 t where f1 = 1 and f2 = 2 and f3 is null plan (t index (unq1_table1));
