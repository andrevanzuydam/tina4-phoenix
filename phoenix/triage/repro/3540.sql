create database '/tmp/triage-3540.fdb' user sysdba;
create table table1 (id integer, comp1 computed by (cast('' as varchar(25000))), comp2 computed by (cast('' as varchar(25000))), comp3 computed by (cast('' as varchar(25000))));
insert into table1 (id) values (1);
commit;
set list on;
select id, char_length(comp1) c1 from table1;
select * from table1;
