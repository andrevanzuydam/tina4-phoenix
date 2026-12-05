connect '/tmp/triage-1923.fdb' user sysdba;
create sequence g;
set list on;
select 1, -1, gen_id(g, 0), -gen_id(g, 0), null, -null, char_length('ab'), -char_length('ab'), -(1), +1, -1.5, -(-1) from rdb$database;
