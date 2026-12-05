-- #1497: DEFAULT '' on a DATE column is accepted, and fails only when used
create table q (id int, fromdate date default '');
commit;
insert into q (id) values (1);
select * from q;
