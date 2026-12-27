-- #1916: an index on a UTF8 UNICODE column with U+FDFA (decomposes into 18 characters)
create table t (a varchar(6) character set utf8 collate unicode);
create index t_a on t (a);
commit;
insert into t values (_utf8 x'EFB7BA');
commit;
insert into t values (_utf8 x'EFB7BA' || _utf8 x'EFB7BA');
commit;
set list on;
select (select count(*) from t) as rows_in_t, (select count(*) from t where a = _utf8 x'EFB7BA') as found_by_index from rdb$database;
-- a bigger column: six of them
create table t6 (a varchar(6) character set utf8 collate unicode);
create index t6_a on t6 (a);
insert into t6 values (_utf8 x'EFB7BAEFB7BAEFB7BAEFB7BAEFB7BAEFB7BA');
commit;
select count(*) as rows_in_t6 from t6;
-- the report's load: thousands of distinct single code points through an indexed UNICODE column
create table sheet (appearance varchar(6) character set utf8 collate unicode);
create index sheet_a on sheet (appearance);
commit;
set term ^;
execute block as
  declare i int = 32;
begin
  while (i < 65534) do
  begin
    if (i < 55296 or i > 57343) then
      insert into sheet values (unicode_char(:i));
    i = i + 1;
  end
end^
set term ;^
commit;
select count(*) as code_points_loaded from sheet;
select count(*) as found_by_index from sheet where appearance = unicode_char(1488);
set plan on;
select count(*) as ordered_by_index from (select appearance from sheet order by appearance);
set plan off;
