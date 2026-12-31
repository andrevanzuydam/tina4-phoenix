-- 2_no_charset_source.sql: finding 2
create database 'r.fdb' default character set utf8;
create table t (i int, d date, b boolean, big int, ix int);
create index t_ix on t(ix);
commit;
insert into t values (1, date '2026-12-21', true, 2, 3);
commit;
alter table t alter i type varchar(12);
alter table t alter d type varchar(12);
alter table t alter b type varchar(5);   -- 6.0 only (issue 8945), 5.0 refuses it
commit;
-- accepted before the patch, implementation limit error after it
alter table t alter big type varchar(10000);
commit;
-- accepted before the patch, may fail with "key size" after it
alter table t alter ix type varchar(600);
commit;
rollback;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
select * from t;
