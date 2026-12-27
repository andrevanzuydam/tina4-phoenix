-- Issue 6543 (CORE6301) No dependency check on parameter names of external/UDR procedures.
-- Our log: Fixed - renaming GEN_ROWS's output N is refused, "cannot delete PARAMETER ... there are 1 dependencies", same as PSQL.
-- Uses the shipped udrcpp_example!gen_rows (plugins/udr) in place of the reporter's own UDR.
-- Expected: the UDR works (1..3); ALTER renaming output N to N_2 fails with "cannot delete ... PARAMETER ... there are
-- 1 dependencies"; the PSQL control case fails the same way; the parent still works afterwards.
create database '/tmp/r6543.fdb' user sysdba;
set term ^;
create procedure gen_rows (start_n integer not null, end_n integer not null) returns (n integer not null)
    external name 'udrcpp_example!gen_rows' engine udr^
commit^
create procedure test_procedure returns (number integer) as
begin
  for select n from gen_rows(1, 3) into :number do suspend;
end^
commit^
set term ;^
select * from test_procedure;
alter procedure gen_rows (start_n integer not null, end_n integer not null) returns (n_2 integer not null)
    external name 'udrcpp_example!gen_rows' engine udr;
commit;
-- PSQL control
set term ^;
create procedure psql_rows returns (n integer) as begin n = 1; suspend; end^
create procedure psql_parent returns (number integer) as begin for select n from psql_rows into :number do suspend; end^
commit^
alter procedure psql_rows returns (n_2 integer) as begin n_2 = 1; suspend; end^
commit^
set term ;^
set list on;
select rdb$parameter_name out_param_now from rdb$procedure_parameters where rdb$procedure_name = 'GEN_ROWS' and rdb$parameter_type = 1;
select count(*) parent_rows_after from test_procedure;
