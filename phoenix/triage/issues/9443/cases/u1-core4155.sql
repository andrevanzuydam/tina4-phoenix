-- firebird-qa core_4155 (packaged UDR, RECREATE PACKAGE BODY). Expected: SUM_ARGS 1443 (master)

    set term ^;
    create or alter package pkg
    as
    begin
        function sum_args (
            n1 integer,
            n2 integer,
            n3 integer
        ) returns integer;
    end
    ^
    recreate package body pkg
    as
    begin
        function sum_args (
            n1 integer,
            n2 integer,
            n3 integer
        ) returns integer
            external name 'udrcpp_example!sum_args'
            engine udr; -- error with the semi-colon and works without it
    end
    ^
    set term ;^
    commit;
    set list on;
    select pkg.sum_args(111,555,777) from rdb$database;

connect '/tmp/red.fdb' user SYSDBA;
select pkg.sum_args(1,2,3) as new_att from rdb$database;
