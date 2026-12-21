set term ^;
create procedure p1 returns (r varchar(20)) as begin r = 'old'; suspend; end^
create procedure p2 returns (r varchar(20)) as begin select r from p1 into :r; suspend; end^
set term ;^
commit;
select 'before' c, r from p2;
commit;
set term ^;
alter procedure p1 returns (r varchar(20)) as begin r = 'new'; suspend; end^
set term ;^
commit;
select 'direct' c, r from p1;
select 'through p2' c, r from p2;
