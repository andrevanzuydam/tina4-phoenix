-- Issue 5106 (CORE4808) Definition of computed field not properly stored.
-- Our log: Fixed - both computed fields keep their full source.
-- Expected: RDB$COMPUTED_SOURCE of CF_ON_TABLE is the full ((select first 1 u."Created" from "Users" u)) and SP's is ((select 1 from rdb$database)), not ")".
create database '/tmp/r5106.fdb' user sysdba;
create table "Users" ("Created" timestamp);
commit;
RECREATE TABLE CREATEME (
    NEW_FIELD          INTEGER NOT NULL,
    CF_ON_TABLE        COMPUTED BY ((select first 1 u."Created" from "Users" u)),
    SP                 COMPUTED BY ((select 1 from rdb$database))
);
commit;
set list on;
select rf.rdb$field_name fld, f.rdb$computed_source src
from rdb$relation_fields rf join rdb$fields f on f.rdb$field_name = rf.rdb$field_source and f.rdb$schema_name = rf.rdb$field_source_schema_name
where rf.rdb$relation_name = 'CREATEME' and f.rdb$computed_source is not null order by rf.rdb$field_position;
