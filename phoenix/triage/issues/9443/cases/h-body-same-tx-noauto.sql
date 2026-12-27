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
alter package pk_d as begin function f_n returns integer; procedure p_n returns (r integer); procedure p_s returns (r integer); end^
create package body pk_d as begin function f_n returns integer as begin return 19; end procedure p_n returns (r integer) as begin r = 19; end procedure p_s returns (r integer) as begin r = 19; suspend; end end^
select pk_d.f_n() as h_same_tx from rdb$database^
commit^
select pk_d.f_n() as h_after_commit from rdb$database^
