set term ^;
create package pk_k as begin function f(x integer) returns integer; end^
create package body pk_k as begin function f(x integer) returns integer as begin return x + 1; end end^
commit^
select pk_k.f(1) as k_before from rdb$database^
alter package pk_k as begin function f(x integer, y integer) returns integer; end^
commit^
select pk_k.f(1, 2) as k_unimpl from rdb$database^
create package body pk_k as begin function f(x integer, y integer) returns integer as begin return x + y; end end^
commit^
select pk_k.f(1, 2) as k_after from rdb$database^
