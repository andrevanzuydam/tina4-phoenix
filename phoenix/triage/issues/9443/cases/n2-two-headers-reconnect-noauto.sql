set autoddl off;
set term ^;
create package pk_d as begin function f_n returns integer; procedure p_n returns (r integer); procedure p_s returns (r integer); end^
commit^
create package body pk_d as begin
  function f_n returns integer as begin return 18; end
  procedure p_n returns (r integer) as begin r = 18; end
  procedure p_s returns (r integer) as begin r = 18; suspend; end
end^
commit^
select pk_d.f_n() as before_alter from rdb$database^
alter package pk_d as begin function f_n(x integer) returns integer; procedure p_n returns (r integer); procedure p_s returns (r integer); end^
alter package pk_d as begin function f_n(x integer, y integer) returns integer; procedure p_n returns (r integer); procedure p_s returns (r integer); end^
select pk_d.f_n(1, 2) as two_headers_in_tx from rdb$database^
commit^
select pk_d.f_n(1, 2) as two_headers_after from rdb$database^
connect '/tmp/red.fdb' user SYSDBA^
select pk_d.f_n(1, 2) as after_reconnect from rdb$database^
