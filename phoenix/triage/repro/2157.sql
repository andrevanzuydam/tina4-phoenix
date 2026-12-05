-- #2157: unknown variable in the SYSTEM namespace
set list on;
select rdb$get_context('SYSTEM', 'UNKNOWN') as v from rdb$database;
select rdb$get_context('USER_SESSION', 'UNKNOWN') as v from rdb$database;
