-- 3_nchar.sql: finding 3. Expected: 21 (ISO8859_1), length 12, in all three rows
create database 'r.fdb' default character set utf8;
create table t (a varchar(10) character set win1250, b varchar(10), c int);
commit;
alter table t alter a type nchar varying(12);
alter table t alter b type nchar varying(12);
alter table t alter c type nchar varying(12);
commit;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
