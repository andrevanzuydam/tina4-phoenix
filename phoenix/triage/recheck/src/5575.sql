-- Issue 5575 (CORE5297) Input parameter mismatch while altering a recursive procedure in the same connection.
-- Our log: Fixed - the ALTER with the new parameter succeeds in the same connection.
-- Expected: step 3 succeeds without "Input parameter mismatch"; TESTPROC then has 2 input parameters.
create database '/tmp/r5575.fdb' user sysdba;
set term ^;
create or alter procedure TESTPROC (P1 integer) returns (P11 integer) as
begin
  select p11 from testproc(:p1) into p11;
  suspend;
end^
commit^
create or alter procedure TESTPROC2 (P1 integer) returns (P11 integer) as
begin
  select p11 from testproc(:p1) into p11;
  suspend;
end^
commit^
create or alter procedure TESTPROC (P1 integer, P2 integer = 0) returns (P11 integer) as
begin
  select p11 from testproc(:p1, :p2) into p11;
  suspend;
end^
commit^
set term ;^
set list on;
select count(*) testproc_inputs from rdb$procedure_parameters where rdb$procedure_name = 'TESTPROC' and rdb$parameter_type = 0;
