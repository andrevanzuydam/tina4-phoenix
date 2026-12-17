set list on;
create table sb (id int, v varchar(1));
commit;
select f.rdb$character_set_id cs_before, f.rdb$field_length bytes_before from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source where r.rdb$relation_name = 'SB' and r.rdb$field_name = 'V';
alter table sb alter v set default 'x', alter v type varchar(2);
commit;
select f.rdb$character_set_id cs_after, f.rdb$field_length bytes_after from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source where r.rdb$relation_name = 'SB' and r.rdb$field_name = 'V';
insert into sb (id, v) values (1, 'éé');
select v, octet_length(v) from sb;
