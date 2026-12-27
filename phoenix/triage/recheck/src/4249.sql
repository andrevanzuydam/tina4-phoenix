create database '/tmp/triage-4249.fdb' user sysdba;
set list on;
-- 4249
recreate table t (f1 int, f2 int, f3 int, f4 int, f5 int, f6 int, f7 int, f8 int, f9 int, f10 int,
  f11 int, f12 int, f13 int, f14 int, f15 int, f16 int, f17 int,
  unique (f1, f2, f3, f4, f5, f6, f7, f8, f9, f10, f11, f12, f13, f14, f15, f16, f17));
commit;
create table t2 (x int unique);
commit;
select trim(rdb$relation_name) tab from rdb$relations where rdb$relation_name in ('T', 'T2');
