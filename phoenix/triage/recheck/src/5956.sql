-- Issue 5956: isql crash on SELECT * from a table "renamed" by UPDATE of RDB$RELATIONS.
-- Our log: Can't happen any more - UPDATE of RDB$RELATIONS is refused since 3.0.
-- Expected now: the UPDATE fails (no permission / read-only system table), SELECT * FROM CRASH fails "Table unknown",
--   SELECT * FROM STEPONE works; isql does not crash.
create table stepone (dummy integer);
commit;
update rdb$relations set rdb$relation_name = 'CRASH' where rdb$relation_name = 'STEPONE';
commit;
select * from crash;
select count(*) as stepone_rows from stepone;
