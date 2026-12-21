-- 8_default_none.sql. Expected: A 51, then 0 (NONE) for B and C; no crash
create database 'r.fdb';
create table t (a varchar(10) character set win1250, b varchar(10), c int);
commit;
alter table t alter a to a2, alter a2 type varchar(12),
  alter b to b2, alter b2 type varchar(12),
  alter c to c2, alter c2 type varchar(12);
commit;
-- text kept as NONE must stay NONE after the default changes
alter database set default character set utf8;
commit;
alter table t alter b2 type varchar(14);
commit;
select r.rdb$field_name, f.rdb$character_set_id, f.rdb$field_length
from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
