-- Expected (written before running): after two ALTERs in one transaction and COMMIT, RDB$FUNCTION_ARGUMENTS has the return value, X, Y and Z, in the same and in a new attachment (5.0 behaviour)
set autoddl off;
set term ^;
create function f(x integer) returns integer as begin return x; end^
commit^
alter function f(x integer, y integer) returns integer as begin return x + y; end^
alter function f(x integer, y integer, z integer) returns integer as begin return x + y + coalesce(z, 100); end^
commit^
select coalesce(trim(rdb$argument_name), '<return>') as same_att from rdb$function_arguments where rdb$function_name = 'F' order by rdb$argument_position^
connect '/tmp/red.fdb' user SYSDBA^
select coalesce(trim(rdb$argument_name), '<return>') as new_att from rdb$function_arguments where rdb$function_name = 'F' order by rdb$argument_position^
select f(1, 2, 3) as call3 from rdb$database^
