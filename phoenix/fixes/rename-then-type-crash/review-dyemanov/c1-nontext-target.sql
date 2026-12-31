-- dyemanov on #9479, DdlNodes.epp:11440: clear the column's collation also when the new type isn't (non-blob) text.
-- Expected (theory): VARCHAR -> INTEGER refused on both. VARCHAR UTF8 COLLATE UNICODE_CI -> BLOB SUB_TYPE TEXT
-- CHARACTER SET WIN1252, if allowed: master and the branch keep RDB$COLLATION_ID 3 on the column (a UTF8 collation id
-- read against WIN1252); a fix clears it to <null>.
create table t (c varchar(10) character set utf8 collate unicode_ci, n varchar(10) character set utf8 collate unicode_ci);
insert into t values ('abc', '12');
commit;
alter table t alter n type integer;
alter table t alter c type blob sub_type text character set win1252;
commit;
select trim(r.rdb$field_name) as col, f.rdb$field_type as ftype, f.rdb$character_set_id as cs, r.rdb$collation_id as rfr_coll, f.rdb$collation_id as fld_coll
  from rdb$relation_fields r join rdb$fields f on f.rdb$field_name = r.rdb$field_source where r.rdb$relation_name = 'T' order by 1;
select c from t;
