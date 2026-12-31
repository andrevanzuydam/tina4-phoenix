-- 1_none_capacity.sql: finding 1
create database 'r.fdb' default character set utf8;
create table t (v varchar(10) character set utf8);
create table o (v varchar(10) character set utf8);
commit;
insert into t values ('žluťoučký');
insert into o values ('žluťoučký');
commit;
alter table t alter v type varchar(10) character set none;
alter table o alter v type varchar(10) character set octets;
commit;
-- expected: both ALTERs refused, "at least 40 characters"; both rows readable
select octet_length(v) from t;
select octet_length(v) from o;
select v from t;
