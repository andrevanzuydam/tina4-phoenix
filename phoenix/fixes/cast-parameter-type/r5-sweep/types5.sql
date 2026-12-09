set planonly;
set sqlda_display on;
select cast(case when 1 = 1 then ? else ? end as numeric(18,4)), cast(? as numeric(18,4)) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as numeric(4,1)), cast(? as numeric(4,1)) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as decfloat(16)), cast(? as decfloat(16)) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as int128), cast(? as int128) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as blob sub_type binary), cast(? as blob sub_type binary) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as boolean), cast(? as boolean) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as timestamp with time zone), cast(? as timestamp with time zone) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as float), cast(? as float) from rdb$database;
select cast(case when 1 = 1 then ? else ? end as smallint), cast(? as smallint) from rdb$database;
set sqlda_display off;
set planonly;
set list on;
set term ^;
execute block returns (a varchar(60), b varchar(60)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as numeric(18,4)), cast(? as numeric(18,4)) from rdb$database') (1.23456, 0, 1.23456) into a, b; suspend; end^
execute block returns (a varchar(60), b varchar(60)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as int128), cast(? as int128) from rdb$database') ('170141183460469231731687303715884105727', 0, '170141183460469231731687303715884105727') into a, b; suspend; end^
execute block returns (a varchar(60), b varchar(60)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as boolean), cast(? as boolean) from rdb$database') ('true', null, 'true') into a, b; suspend; end^
execute block returns (a varchar(60), b varchar(60)) as begin execute statement ('select cast(case when 1 = 1 then ? else ? end as smallint), cast(? as smallint) from rdb$database') (70000, 1, 70000) into a, b; suspend; end^
set term ;^
