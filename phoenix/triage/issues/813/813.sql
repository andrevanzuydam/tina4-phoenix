-- #813: after widening a domain, a value only the new width allows broke the SELECT
create domain dom_test varchar(2);
create table tbl_test (f1 smallint not null, f2 dom_test);
insert into tbl_test values (1, 'ab');
commit;
alter domain dom_test type varchar(3);
commit;
insert into tbl_test values (2, 'ab');
insert into tbl_test values (3, 'abc');
commit;
select * from tbl_test;
