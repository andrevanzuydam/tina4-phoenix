-- 5_domain_and_collation.sql. Expected: 51 (WIN1250), PXW_CSY for A, WIN_CZ for B
create database 'r.fdb' default character set utf8;
create domain d_win varchar(10) character set win1250 collate win_cz;
create table t (a d_win collate pxw_csy, b d_win);
commit;
insert into t values ('žába', 'žába');
commit;
alter table t alter a to a2, alter a2 type varchar(12), alter b set default 'x', alter b type varchar(12);
commit;
select r.rdb$field_name, f.rdb$character_set_id, l.rdb$collation_name
from rdb$relation_fields r
join rdb$fields f on f.rdb$field_name = r.rdb$field_source
join rdb$collations l on l.rdb$character_set_id = f.rdb$character_set_id
  and l.rdb$collation_id = coalesce(r.rdb$collation_id, f.rdb$collation_id)
where r.rdb$relation_name = 'T' order by r.rdb$field_position;
select * from t;
