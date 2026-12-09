create table t (id integer, v varchar(20), ts timestamp with time zone);
insert into t values (1, 'abc', timestamp '2026-12-09 10:00:00 +02:00');
create sequence g;
commit;
set planonly;
set sqlda_display on;
select cast(iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?) as varchar(10)) from t;
select cast(iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?) as integer) from t;
select cast(iif(1 = 1, ?, ?) * 2 as varchar(10)) from t;
select cast(iif(1 = 1, ?, ?) || iif(1 = 1, ?, ?) as integer) from t;
select cast(iif(1 = 1, ?, ?) || iif(1 = 1, ?, ?) as varchar(10)) from t;
select cast(-iif(1 = 1, ?, ?) as varchar(10)) from t;
select cast(upper(iif(1 = 1, ?, ?)) as integer) from t;
select cast(upper(iif(1 = 1, ?, ?)) as varchar(5)) from t;
select cast(trim(iif(1 = 1, ?, ?)) as date) from t;
select cast(substring(iif(1 = 1, ?, ?) from 1 for 2) as integer) from t;
select cast(char_length(iif(1 = 1, ?, ?)) as varchar(5)) from t;
select cast(iif(1 = 1, ?, ?) at time zone 'UTC' as varchar(40)) from t;
select cast(iif(1 = 1, ?, ?) at time zone iif(1 = 1, ?, ?) as timestamp with time zone) from t;
select cast(extract(year from iif(1 = 1, ?, ?)) as varchar(5)) from t;
select cast(gen_id(g, iif(1 = 1, ?, ?)) as varchar(20)) from t;
select cast(list(iif(1 = 1, ?, ?)) as varchar(20)) from t;
select cast(coalesce(iif(1 = 1, ?, ?), iif(1 = 1, ?, ?)) as integer) from t;
select cast(nullif(iif(1 = 1, ?, ?), 1) as varchar(5)) from t;
select cast(iif(1 = 1, ?, ?) = 1 as boolean) from t;
select cast(lpad(iif(1 = 1, ?, ?), 3) as varchar(5)) from t;
select cast(abs(iif(1 = 1, ?, ?)) as varchar(5)) from t;
select cast(iif(1 = 1, ?, ?) - date '2026-01-01' as integer) from t;
select cast(case when 1 = 1 then iif(1 = 1, ?, ?) else iif(1 = 1, ?, ?) end as smallint) from t;
select iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?) from t;
select upper(iif(1 = 1, ?, ?)) from t;
select v from t where v = upper(iif(1 = 1, ?, ?));
select v from t where id = iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?);
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?) as varchar(10)) from t') ('1', '2', '3', '4') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(iif(1 = 1, ?, ?) + iif(1 = 1, ?, ?) as integer) from t') ('1.4', '2', '1.4', '4') into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(trim(iif(1 = 1, ?, ?)) as date) from t') ('2026-01-02', null) into r; suspend; end^
execute block returns (r varchar(40)) as begin
 execute statement ('select cast(upper(iif(1 = 1, ?, ?)) as integer) from t') ('12', null) into r; suspend; end^
set term ;^
