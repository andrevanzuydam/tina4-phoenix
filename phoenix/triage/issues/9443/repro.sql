set list on;
set term ^;
create package pk_d as begin function f_n returns integer; end^
commit^
create package body pk_d as begin function f_n returns integer as begin return 18; end end^
commit^
select pk_d.f_n() as before_alter from rdb$database^
alter package pk_d as begin function f_n returns integer; end^
commit^
select pk_d.f_n() as after_alter from rdb$database^
set term ;^
