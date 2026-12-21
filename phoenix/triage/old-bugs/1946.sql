create table blb1 (id int, col blob sub_type text); create table blb2 (id int, col blob sub_type text); commit;
insert into blb1 values (1, 'asd'); insert into blb1 values (1, 'asd'); insert into blb2 values (1, 'asd'); commit;
select count(*) distinct_rows from (select distinct * from blb1);
select count(*) union_rows from (select * from blb1 union select * from blb2);
select id from blb1 order by col;
select count(*) from blb1 group by col;
