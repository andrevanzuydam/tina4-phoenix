create database 'r.fdb' default character set utf8;
create table t (id int, note varchar(20) character set win1250);
commit;
alter table t alter column note type varchar(20) character set utf8;
commit;
set list on;
select cs.rdb$character_set_name cs_after, f.rdb$field_length bytes_after from rdb$relation_fields rf join rdb$fields f on f.rdb$field_name = rf.rdb$field_source join rdb$character_sets cs on cs.rdb$character_set_id = f.rdb$character_set_id where rf.rdb$relation_name = 'T' and rf.rdb$field_name = 'NOTE';
