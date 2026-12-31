-- dyemanov on #9479, PackageNodes.epp:792: does ALTER of a package constant attach the database default charset?
-- Expected (theory): CREATE gives UTF8 (4) on both; ALTER: branch UTF8, master NONE or a crash.
set term ^;
create package p as begin constant c varchar(5) = 'abc'; end^
set term ;^
commit;
select 'after create' as step, f.rdb$character_set_id as cs, f.rdb$field_length as len
  from rdb$constants k join rdb$fields f on f.rdb$field_name = k.rdb$field_source where k.rdb$constant_name = 'C';
set term ^;
alter package p as begin constant c varchar(10) = 'abcdef'; end^
set term ;^
commit;
select 'after alter' as step, f.rdb$character_set_id as cs, f.rdb$field_length as len
  from rdb$constants k join rdb$fields f on f.rdb$field_name = k.rdb$field_source where k.rdb$constant_name = 'C';
select p.c as val from rdb$database;
-- With a COLLATE and with an explicit charset in the new type. Expected (theory): the same on both engines.
set term ^;
alter package p as begin constant c varchar(10) collate unicode_ci = 'abc'; constant d varchar(4) character set win1252 = 'x'; end^
set term ;^
commit;
select k.rdb$constant_name as name, f.rdb$character_set_id as cs, f.rdb$collation_id as coll, f.rdb$field_length as len
  from rdb$constants k join rdb$fields f on f.rdb$field_name = k.rdb$field_source order by 1;
set term ^;
alter package p as begin constant c varchar(12) = 'abc'; constant d varchar(6) = 'x'; end^
set term ;^
commit;
select k.rdb$constant_name as name, f.rdb$character_set_id as cs, f.rdb$collation_id as coll, f.rdb$field_length as len
  from rdb$constants k join rdb$fields f on f.rdb$field_name = k.rdb$field_source order by 1;
