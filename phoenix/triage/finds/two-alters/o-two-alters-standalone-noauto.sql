set autoddl off;
set term ^;
create function f(x integer) returns integer as begin return x; end^
commit^
alter function f(x integer, y integer) returns integer as begin return x + y; end^
alter function f(x integer, y integer, z integer) returns integer as begin return x + y + z; end^
select f(1, 2, 3) as standalone_in_tx from rdb$database^
commit^
select f(1, 2, 3) as standalone_after from rdb$database^
