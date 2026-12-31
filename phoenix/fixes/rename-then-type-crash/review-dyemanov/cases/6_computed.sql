-- 6_computed.sql. Expected: C1 WIN1250, C2 UTF8, C3 follows its expression, B1 text UTF8, no crash
create database 'r.fdb' default character set utf8;
create table t (
  v varchar(10) character set win1250,
  c1 varchar(10) character set win1250 computed by (v),
  c2 varchar(10) character set win1250 computed by (v),
  c3 int computed by (1),
  b1 blob computed by ('x'));
commit;
insert into t (v) values ('žába');
commit;
alter table t
  alter c1 type varchar(12) computed by (v || 'a'),
  alter c2 type varchar(12) character set utf8 computed by (v || 'a'),
  alter c3 computed by (v || 'b'),
  alter b1 type blob sub_type text character set utf8 computed by (v || 'c');
commit;
select r.rdb$field_name, f.rdb$field_type, f.rdb$field_sub_type, f.rdb$character_set_id
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
set blob all;
select * from t;
