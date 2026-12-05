create database '/tmp/triage-1739.fdb' user sysdba;
set term ^;
create procedure inner_p (a integer, b integer) returns (r integer) as begin r = a + b; suspend; end^
create procedure outer_p returns (r integer) as begin select r from inner_p(1, 2) into :r; suspend; end^
set term ;^
commit;
select * from outer_p;
set term ^;
alter procedure inner_p (a integer) returns (r integer) as begin r = a; suspend; end^
set term ;^
commit;
select * from outer_p;
recreate table works (empnum char(3) not null, pnum char(3) not null, hours decimal(5,0));
recreate view subsp as select empnum, pnum, hours from works where empnum = 'E3' with check option;
commit;
insert into works values ('E3', 'P2', 20);
update subsp set empnum = 'E9' where pnum = 'P2';
