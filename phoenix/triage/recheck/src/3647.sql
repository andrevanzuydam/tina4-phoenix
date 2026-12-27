create database '/tmp/triage-3647.fdb' user sysdba;
set list on;
-- 3647
create table testit (id int not null, seq bigint not null, text varchar(100));
set term ^;
create trigger testit_ai0 for testit active after insert position 0 as begin update testit set seq = seq + 1 where id = new.id; end^
set term ;^
commit;
insert into testit values (1, 1, 'a');
commit;
drop table testit;
commit;
select count(*) left_3647 from rdb$relations where rdb$relation_name = 'TESTIT';
