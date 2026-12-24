-- issue 3153 (CORE-2759): the error for a view with dependencies says TABLE.
-- Expected: "cannot delete" names VIEW V. Commit 0411da9f59 is listed on the issue. Prediction: VIEW on all.
create view v (z) as select 1 from rdb$database;
create view v2 (z) as select 1 from v;
commit;
drop view v;
