-- #1916: an index on a UTF8 UNICODE column with U+FDFA (decomposes into 18 characters)
create table t (a varchar(6) character set utf8 collate unicode);
create index t_a on t (a);
commit;
insert into t values (_utf8 x'EFB7BA');
commit;
insert into t values (_utf8 x'EFB7BA' || _utf8 x'EFB7BA');
commit;
set list on;
select count(*) as rows_in_t, (select count(*) from t where a = _utf8 x'EFB7BA') as found_by_index from rdb$database;
-- a bigger column: six of them
create table t6 (a varchar(6) character set utf8 collate unicode);
create index t6_a on t6 (a);
insert into t6 values (_utf8 x'EFB7BAEFB7BAEFB7BAEFB7BAEFB7BAEFB7BA');
commit;
select count(*) as rows_in_t6 from t6;
