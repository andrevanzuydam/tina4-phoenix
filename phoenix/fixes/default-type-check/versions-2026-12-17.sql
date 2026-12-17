set list on;
select rdb$get_context('SYSTEM','ENGINE_VERSION') as v from rdb$database;
create table t (id int, fromdate date default '');
commit;
insert into t (id) values (1);
