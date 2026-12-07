-- #1361 the official way: isql only, no driver.
create table t (field1 varchar(10));
insert into t values ('abcdefghij');
insert into t values ('a_c_e_g_ij');
commit;

-- 1. How the server describes the pattern parameter (prepared, not run).
set sqlda_display on;
set planonly on;
select count(*) from t where field1 like ?;
select count(*) from t where field1 similar to ?;
select count(*) from t where field1 starting with ?;
select count(*) from t where field1 containing ?;
set planonly off;
set sqlda_display off;

-- 2. The engine's own path, as the reporter ran it: EXECUTE STATEMENT with a pattern longer than the column.
set term ^;
execute block returns (like_long int, like_escape int, similar_long int) as
begin
  execute statement ('select count(*) from t where field1 like ?') ('%abc%xxxxxxxxxxx') into :like_long;
  execute statement ('select count(*) from t where field1 like ? escape ''#''') ('a#_c#_e#_g#_ij') into :like_escape;
  execute statement ('select count(*) from t where field1 similar to ?') ('%(abc|defghijklmnop)%') into :similar_long;
  suspend;
end^
set term ;^
