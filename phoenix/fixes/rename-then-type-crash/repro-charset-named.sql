create database '/tmp/cs2.fdb' user SYSDBA password 'masterkey' default character set utf8;
set list on;
create table sb (id int, v varchar(1));
commit;
alter table sb alter v set default 'x', alter v type varchar(2) character set utf8;
commit;
select f.rdb$character_set_id cs_after, f.rdb$field_length bytes_after from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source where r.rdb$relation_name = 'SB' and r.rdb$field_name = 'V';
