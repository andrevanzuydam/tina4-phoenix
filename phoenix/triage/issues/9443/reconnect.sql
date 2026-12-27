-- 9443 probe (written first): if the crash comes from a stale DSQL-level function entry, a reconnect
-- before the call avoids it and gives the "unimplemented package" error; if it's the engine cache, it still crashes.
set list on;
set term ^;
create package pk_d as begin function f_n returns integer; end^
commit^
create package body pk_d as begin function f_n returns integer as begin return 18; end end^
commit^
select pk_d.f_n() as before_alter from rdb$database^
select rdb$function_id as id_before from rdb$functions where rdb$package_name = 'PK_D'^
alter package pk_d as begin function f_n returns integer; end^
commit^
select rdb$function_id as id_after_alter from rdb$functions where rdb$package_name = 'PK_D'^
connect '/tmp/red.fdb' user SYSDBA^
select pk_d.f_n() as after_reconnect from rdb$database^
set term ;^
select rdb$function_id, trim(rdb$function_name) n from rdb$functions where rdb$package_name = 'PK_D';
