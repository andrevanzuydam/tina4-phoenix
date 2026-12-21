create table table1 (f1 int, f2 int); commit;
insert into table1 values (1, 0); insert into table1 values (2, 1); insert into table1 values (1, 0); insert into table1 values (2, 1); commit;
create index table1_idx1 on table1 (f1, f2); commit;
set plan on;
select count((select first 1 r1.f1 from table1 r1 where r1.f1 = r.f1 and r1.f1 = (select max(r2.f1) from table1 r2))) n from table1 r;
set plan off;
select sum(s.mon$record_seq_reads) seq_reads, sum(s.mon$record_idx_reads) idx_reads from mon$table_stats t join mon$record_stats s on s.mon$stat_id = t.mon$record_stat_id where t.mon$table_name = 'TABLE1' and t.mon$stat_group = 1;
