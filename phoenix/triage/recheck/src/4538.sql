create database '/tmp/triage-4538.fdb' user sysdba;
set list on;
-- 4538
create table mytable (id int);
alter table mytable add mycolumn varchar(50) character set iso8859_1;
commit;
alter table mytable alter column mycolumn type varchar(50) character set iso8859_2;
commit;
select trim(cs.rdb$character_set_name) charset_now from rdb$relation_fields rf
  join rdb$fields f on f.rdb$field_name = rf.rdb$field_source
  join rdb$character_sets cs on cs.rdb$character_set_id = f.rdb$character_set_id
  where rf.rdb$relation_name = 'MYTABLE' and rf.rdb$field_name = 'MYCOLUMN';
