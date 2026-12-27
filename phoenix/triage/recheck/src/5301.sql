-- Issue 5301: comments after a view's last line (before the ';') are lost from RDB$VIEW_SOURCE.
-- Our log: Fixed - the trailing comments are in RDB$VIEW_SOURCE.
-- Expected now: view source and isql -x text both end with the three '--' comment lines.
create database '/tmp/triage-5301.fdb' user sysdba;
create or alter view v_bar as select 2 id from rdb$database where 1=1 -- and 2=2
-- ... plus very clever comment after the last line of query
-- but before semicolon, so it should be saved in our database.
;
commit;
set blob all;
set list on;
select rdb$view_source from rdb$relations where rdb$relation_name='V_BAR';
show view v_bar;
