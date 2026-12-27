-- controls for r7, expected (written before running): c1 20; c2 20 (the failing CREATE TABLE has nothing to do with the package); c3 18 if the failed drop takes the RECREATE's cache version, 20 if not
set autoddl off;
set term ^;
create package pk_d as begin function f_n returns integer; end^
create package body pk_d as begin function f_n returns integer as begin return 18; end end^
create exception e_stop 'stop'^
commit^
recreate package body pk_d as begin function f_n returns integer as begin return 20; end end^
commit^
select pk_d.f_n() as c1 from rdb$database^
recreate package body pk_d as begin function f_n returns integer as begin return 21; end end^
create table t_bad (a integer, a integer)^
commit^
select pk_d.f_n() as c2 from rdb$database^
create trigger t_stop after drop package body as begin exception e_stop; end^
commit^
recreate package body pk_d as begin function f_n returns integer as begin return 22; end end^
drop package body pk_d^
commit^
select pk_d.f_n() as c3 from rdb$database^
select trim(rdb$package_name), (select count(*) from rdb$functions f where f.rdb$package_name = 'PK_D' and f.rdb$function_blr is not null) blr_rows from rdb$packages where rdb$package_name = 'PK_D'^
connect '/tmp/red.fdb' user SYSDBA^
select pk_d.f_n() as c3_new_attachment from rdb$database^
