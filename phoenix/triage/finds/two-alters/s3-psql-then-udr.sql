-- Expected (written before running, 5.0): 6 in the transaction (6.0) or after COMMIT (5.0), and 6 in a new attachment.
-- Theory for master: the second ALTER keeps the first ALTER's mini-scanned cache entry; reload() can't build an external function, so 0 (the PSQL body) or "unimplemented" after COMMIT in this attachment.
set autoddl off;
set term ^;
create function f(n1 integer, n2 integer, n3 integer) returns integer as begin return -1; end^
commit^
alter function f(n1 integer, n2 integer, n3 integer) returns integer as begin return 0; end^
alter function f(n1 integer, n2 integer, n3 integer) returns integer external name 'udrcpp_example!sum_args' engine udr^
select f(1, 2, 3) as in_tx from rdb$database^
commit^
select f(1, 2, 3) as after_commit from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select f(1, 2, 3) as new_attachment from rdb$database^
