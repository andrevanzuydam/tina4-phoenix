-- Issue 6008 (CORE-5744): expression index with a literal matched to a different expression (col || 0 vs col || '00').
-- Log recorded: Fixed - col || 0 no longer matches the col || '00' index (plan NATURAL, count 1).
-- Expected: col||'0' and col||'00' use their own index and return 1; col||0 = 'asd0' never uses ITIDX2 and returns 1.
create database '/tmp/triage-6008.fdb' user sysdba;
recreate table tidx (col varchar(10));
commit;
insert into tidx values ('asd');
commit;
create index itidx1 on tidx computed by (col || '0');
commit;
set plan;
select 1 as r_a from tidx where col || '0' = 'asd0';
select 1 as r_b from tidx where col || 0 = 'asd0';
select 1 as r_c from tidx where col || 0 = 'asd0' plan (tidx natural);
create index itidx2 on tidx computed by (col || '00');
commit;
select 1 as r_d from tidx where col || '00' = 'asd00';
select 1 as r_e from tidx where col || 0 = 'asd0';
select 1 as r_f from tidx where col || 0 = 'asd0' plan (tidx natural);
-- reporter's final shape: only the '00' index present
drop index itidx1;
commit;
select 1 as r_g from tidx where col || 0 = 'asd0';
select count(*) as cnt_g from tidx where col || 0 = 'asd0';
