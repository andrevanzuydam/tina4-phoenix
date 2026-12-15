set list on;
create table a (x int); create table b (y int); commit;
insert into a values (1); insert into b values (1); commit;
select count(*) n from a, b where a.rdb$db_key || b.rdb$db_key > x'00';
