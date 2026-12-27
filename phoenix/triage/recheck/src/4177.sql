create database '/tmp/triage-4177.fdb' user sysdba;
set list on;
-- 4177
recreate global temporary table ttt$t1 (id int);
commit;
recreate global temporary table ttt$t1 (id int primary key, ref_id int,
  constraint ttt$fk foreign key (ref_id) references ttt$t1 (id));
commit;
select trim(rdb$constraint_name) cname, trim(rdb$constraint_type) ctype from rdb$relation_constraints
  where rdb$relation_name = 'TTT$T1' and rdb$constraint_type in ('PRIMARY KEY', 'FOREIGN KEY') order by 2;
