create table test(id int constraint test_pk primary key, f01 int); commit;
set term ^;
create trigger trg_test for test after insert or update as begin new.f01 = 7; end^
set term ;^
rollback;
select count(*) triggers from rdb$triggers where rdb$trigger_name = 'TRG_TEST';
insert into test values (1, 1);
update test set f01 = 2;
select * from test;
