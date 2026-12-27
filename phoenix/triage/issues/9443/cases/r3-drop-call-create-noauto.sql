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
drop package body pk_d^
select pk_d.f_n() as r3_after_drop from rdb$database^
create package body pk_d as begin function f_n returns integer as begin return 19; end procedure p_n returns (r integer) as begin r = 19; end procedure p_s returns (r integer) as begin r = 19; suspend; end end^
select pk_d.f_n() as r3_new_in_tx from rdb$database^
commit^
select pk_d.f_n() as r3_after_commit from rdb$database^
execute procedure pk_d.p_n^
