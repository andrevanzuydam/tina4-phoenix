-- issue 2237 (CORE-5987): a too long parameter compared with a short column, once and twice with OR.
-- Expected: both give 0 rows and no error. Bug: the OR form gives "string truncation".
-- PSQL parameters (EXECUTE STATEMENT), because isql can't bind '?'. Prediction: both 0, no error.
create table test (text varchar(10)); commit;
insert into test values ('111'); commit;
set term ^;
execute block returns (one_cmp int, two_cmp int) as begin
  execute statement ('select count(*) from test where text = ?') ('12345678912345678') into one_cmp;
  execute statement ('select count(*) from test where (text = ? or text = ?)') ('12345678912345678', '12345678912345678') into two_cmp;
  suspend;
end^
set term ;^
