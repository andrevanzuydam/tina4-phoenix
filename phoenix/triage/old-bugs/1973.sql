create table t (a int, b computed by (a * 2)); commit;
insert into t (a) values (5); commit;
alter table t alter b type int;
commit;
select iif(f.rdb$computed_blr is null, 'plain', 'computed') b_is from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source where r.rdb$relation_name = 'T' and r.rdb$field_name = 'B';
update t set b = 1;
select * from t;
