-- How many new formats do two ALTERs of one table in one transaction make, with no failure? (master baseline)
-- Expected (theory): H (no statement loads H in between) 1 new format; J (a SELECT loads J in between) 2 new formats.
set autoddl off;
set list on;
create table h (id int, s varchar(10));
create table j (id int, s varchar(10));
commit;
insert into h values (1,'a'); insert into j values (1,'a');
commit;
alter table h alter s type varchar(20);
alter table h add n2 int;
alter table j alter s type varchar(20);
select count(*) as loads_j from j;
alter table j add n2 int;
commit;
select trim(r.rdb$relation_name) t, r.rdb$format, (select count(*) from rdb$formats f where f.rdb$relation_id = r.rdb$relation_id) as formats from rdb$relations r where r.rdb$relation_name in ('H','J') order by 1;
