-- 4_view.sql: finding 4. Expected: both commits succeed, T and its view agree on the collation
create database 'r.fdb' default character set utf8;
create table t1 (v varchar(10) character set win1250 collate win_cz);
create view w1 as select v from t1;
create table t2 (v varchar(10) character set utf8 collate unicode_ci);
create view w2 as select v from t2;
commit;
insert into t1 values ('žába');
insert into t2 values ('žába');
commit;
alter table t1 alter v type varchar(10) character set utf8;
commit;
rollback;
alter table t2 alter v type varchar(10) character set win1250;
commit;
rollback;
select r.rdb$relation_name, c.rdb$character_set_name, l.rdb$collation_name,
       r.rdb$collation_id rfr_coll, f.rdb$collation_id fld_coll
from rdb$relation_fields r
join rdb$fields f on f.rdb$field_name = r.rdb$field_source
join rdb$character_sets c on c.rdb$character_set_id = f.rdb$character_set_id
left join rdb$collations l on l.rdb$character_set_id = f.rdb$character_set_id
  and l.rdb$collation_id = coalesce(r.rdb$collation_id, f.rdb$collation_id)
where r.rdb$relation_name in ('T1', 'W1', 'T2', 'W2') order by 1;
select * from w1;
select * from w2;
