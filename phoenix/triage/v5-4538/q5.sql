create database 'r.fdb' default character set utf8;
create table q5 (id int, v varchar(1));
commit;
alter table q5 alter v to v2, alter v2 type varchar(2);
commit;
select 'survived' from rdb$database;
